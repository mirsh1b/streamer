#include "gdextension_interface.h"
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <memory>
#include <vector>
#include <thread>
#include "../native_core/cpu_dispatch.inc"

static_assert(sizeof(void*) == 8, "The experimental bridge targets x86_64 Godot.");

namespace {
GDExtensionClassLibraryPtr library;
GDExtensionInterfaceGetProcAddress get_proc;
GDExtensionInterfaceVariantGetType variant_type;
GDExtensionInterfaceVariantDestroy variant_destroy;
GDExtensionVariantGetInternalPtrFunc packed_ptr;
GDExtensionVariantFromTypeConstructorFunc from_float;
GDExtensionInterfacePackedFloat64ArrayOperatorIndexConst array_at;
GDExtensionPtrBuiltInMethod array_size;
GDExtensionInterfaceStringNameNewWithLatin1Chars name_new;
GDExtensionPtrDestructor name_destroy, string_destroy;
GDExtensionPtrConstructor string_new;
GDExtensionInterfaceClassdbRegisterExtensionClass6 register_class;
GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
GDExtensionInterfaceClassdbUnregisterExtensionClass unregister_class;

// Godot x86_64 String and StringName each occupy one pointer (API dump).
struct Name {
    alignas(void*) unsigned char bytes[sizeof(void*)];
    explicit Name(const char *s) { name_new(bytes, s, false); }
    ~Name() { name_destroy(bytes); }
    Name(const Name&) = delete;
    Name& operator=(const Name&) = delete;
};
struct EmptyString {
    alignas(void*) unsigned char bytes[sizeof(void*)];
    EmptyString() { string_new(bytes, nullptr); }
    ~EmptyString() { string_destroy(bytes); }
};

// Input ABI: immutable terms [0..17], dynamic form, variation, condition,
// morale, cohesion, armor (0/1), utility, CT (0/1), meta (0/1), tactic
// (0=balanced,1=fast,2=default), step. No state or randomness is owned here.
double round_power(const double *t, const double *d) {
    const bool ct = d[7] != 0.0, meta = d[8] != 0.0;
    const double tactic = d[9], step = d[10];
    double power = t[0] + d[0] + d[1] + d[2] + t[1] + d[3] + d[4]*5.0;
    power += t[2];
    power += d[5] != 0.0 ? 5.0 : 0.0;
    power += d[6]*2.0;
    power += t[3]; power += t[4]; power += t[5]; power += t[6];
    power += d[6] > 0.0 ? t[7] : 0.0;
    power += t[8];
    if (ct) { power += t[9]; power += t[10]; }
    power += t[11];
    if (meta) {
        if (ct) power += t[12];
        if (tactic == 0.0) power += t[13];
        else if (tactic == 1.0 && step < 3.0) power += t[14];
        else if (tactic == 2.0 && step >= 3.0) power += t[15];
    }
    if (tactic == 1.0) power += step < 3.0 ? 5.0 : -4.0;
    else if (tactic == 2.0) power += step < 3.0 ? -2.0 : 4.0;
    return std::max(8.0, power*t[16] + t[17]);
}

double evaluate(GDExtensionConstTypePtr a, const double *d) {
    int64_t n = 0;
    array_size(const_cast<void*>(a), nullptr, &n, 0);
    if (n != 18) return NAN;
    return round_power(array_at(a, 0), d);
}
void ptrcall(void*, GDExtensionClassInstancePtr, const GDExtensionConstTypePtr *args, GDExtensionTypePtr ret) {
    double d[11];
    for (int i=0; i<11; ++i) d[i] = *static_cast<const double*>(args[i+1]);
    *static_cast<double*>(ret) = evaluate(args[0], d);
}
GDExtensionVariantGetInternalPtrFunc float_ptr;
void call(void*, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args, GDExtensionInt n, GDExtensionVariantPtr ret, GDExtensionCallError *error) {
    error->error = GDEXTENSION_CALL_OK;
    if (n != 12) { error->error = n < 12 ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS; error->expected = 12; return; }
    double d[11];
    for (int i=0; i<12; ++i) {
        const auto expected = i==0 ? GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY : GDEXTENSION_VARIANT_TYPE_FLOAT;
        if (variant_type(args[i]) != expected) { error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT; error->argument = i; error->expected = expected; return; }
        if (i>0) d[i-1] = *static_cast<double*>(float_ptr(const_cast<void*>(args[i])));
    }
    double value = evaluate(packed_ptr(const_cast<void*>(args[0])), d);
    variant_destroy(ret);
    from_float(ret, &value);
}
// The combat RNG belongs to Godot. This kernel only consumes supplied draws.
GDExtensionVariantGetInternalPtrFunc int_ptr;
GDExtensionVariantFromTypeConstructorFunc from_int;
GDExtensionPtrUtilityFunction engine_exp;

GDExtensionInterfacePackedInt32ArrayOperatorIndexConst packed_int_at;
GDExtensionPtrBuiltInMethod packed_int_size;
GDExtensionVariantGetInternalPtrFunc packed_int_ptr;

int64_t packed_size(GDExtensionPtrBuiltInMethod method, GDExtensionConstTypePtr a) {
    int64_t n = 0;
    method(const_cast<void*>(a), nullptr, &n, 0);
    return n;
}
bool pick_packed(const int32_t *ids, const double *contacts, int64_t n, int side, double draw, int64_t &out) {
    if (!std::isfinite(draw) || draw < 0.0 || draw > 1.0) return false;
    double total = 0.0;
    unsigned seen = 0;
    for (int64_t i=0; i<n; ++i) {
        const int id = ids[i];
        if (id < side*5 || id >= side*5+5) return false;
        const unsigned bit = 1u << id;
        if ((seen & bit) || !std::isfinite(contacts[id]) || contacts[id] < 0.0) return false;
        seen |= bit;
        total += contacts[id];
    }
    double roll = draw * total;
    for (int64_t i=0; i<n; ++i) {
        roll -= contacts[ids[i]];
        if (roll <= 0.0) { out = ids[i]; return true; }
    }
    out = ids[n-1];
    return true;
}
int64_t duel_packed(GDExtensionConstTypePtr ours, GDExtensionConstTypePtr theirs, GDExtensionConstTypePtr contacts, GDExtensionConstTypePtr powers, double draw_a, double draw_b, double draw_kill, int64_t version) {
    const int64_t n_a = packed_size(packed_int_size,ours), n_b = packed_size(packed_int_size,theirs);
    if (n_a < 1 || n_a > 5 || n_b < 1 || n_b > 5 || packed_size(array_size,contacts) != 10 || packed_size(array_size,powers) != 10 || !std::isfinite(draw_kill) || draw_kill < 0.0 || draw_kill > 1.0 || (version != 1 && version != 2)) return -1;
    const double *weights = array_at(contacts,0);
    int64_t a, b;
    if (!pick_packed(packed_int_at(ours,0),weights,n_a,0,draw_a,a) || !pick_packed(packed_int_at(theirs,0),weights,n_b,1,draw_b,b)) return -1;
    const double *power = array_at(powers,0);
    if (!std::isfinite(power[a]) || !std::isfinite(power[b])) return -1;
    const double numbers = static_cast<double>(n_a-n_b);
    const double exponent = -std::clamp((power[a]-power[b])/(version==1 ? 30.0 : 39.0)+numbers*(version==1 ? 0.10 : 0.065), -8.0, 8.0);
    double exp_result = 0.0;
    GDExtensionConstTypePtr exp_args[] = {&exponent};
    engine_exp(&exp_result, exp_args, 1);
    const double chance = std::clamp(1.0/(1.0+exp_result), 0.04, 0.96);
    const int64_t killer = draw_kill < chance ? a : b;
    return a | (b << 4) | (killer << 8);
}
void packed_duel_ptrcall(void*, GDExtensionClassInstancePtr, const GDExtensionConstTypePtr *args, GDExtensionTypePtr ret) {
    *static_cast<int64_t*>(ret) = duel_packed(args[0],args[1],args[2],args[3],*static_cast<const double*>(args[4]),*static_cast<const double*>(args[5]),*static_cast<const double*>(args[6]),*static_cast<const int64_t*>(args[7]));
}
void packed_duel_call(void*, GDExtensionClassInstancePtr, const GDExtensionConstVariantPtr *args, GDExtensionInt n, GDExtensionVariantPtr ret, GDExtensionCallError *error) {
    error->error = GDEXTENSION_CALL_OK;
    if (n != 8) { error->error = n < 8 ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS; error->expected = 8; return; }
    for (int i=0; i<8; ++i) {
        const auto expected = i<2 ? GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY : (i<4 ? GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY : (i<7 ? GDEXTENSION_VARIANT_TYPE_FLOAT : GDEXTENSION_VARIANT_TYPE_INT));
        if (variant_type(args[i]) != expected) { error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT; error->argument = i; error->expected = expected; return; }
    }
    auto ints = [&](int i){ return packed_int_ptr(const_cast<void*>(args[i])); };
    auto doubles = [&](int i){ return packed_ptr(const_cast<void*>(args[i])); };
    auto f = [&](int i){ return *static_cast<const double*>(float_ptr(const_cast<void*>(args[i]))); };
    int64_t result = duel_packed(ints(0),ints(1),doubles(2),doubles(3),f(4),f(5),f(6),*static_cast<const int64_t*>(int_ptr(const_cast<void*>(args[7]))));
    variant_destroy(ret);
    from_int(ret, &result);
}

#include "round_combat.inc"
#include "round_economy.inc"
#include "round_result.inc"
#include "round_batch.inc"

void free_instance(void*, GDExtensionClassInstancePtr) {}
bool registered = false;
void add_method(const Name &cls, const char *method_name, GDExtensionClassMethodCall varcall, GDExtensionClassMethodPtrCall typedcall, GDExtensionVariantType result_type, const GDExtensionVariantType *types, const char *const *names, uint32_t count) {
    Name method(method_name), empty("");
    EmptyString hint;
    std::vector<std::unique_ptr<Name>> arg_names;
    std::vector<GDExtensionPropertyInfo> arguments(count);
    std::vector<GDExtensionClassMethodArgumentMetadata> metadata(count);
    auto meta = [](GDExtensionVariantType type) { return type == GDEXTENSION_VARIANT_TYPE_FLOAT ? GDEXTENSION_METHOD_ARGUMENT_METADATA_REAL_IS_DOUBLE : (type == GDEXTENSION_VARIANT_TYPE_INT ? GDEXTENSION_METHOD_ARGUMENT_METADATA_INT_IS_INT64 : GDEXTENSION_METHOD_ARGUMENT_METADATA_NONE); };
    for (uint32_t i=0; i<count; ++i) {
        arg_names.push_back(std::make_unique<Name>(names[i]));
        arguments[i] = {types[i], arg_names.back()->bytes, empty.bytes, 0, hint.bytes, 6};
        metadata[i] = meta(types[i]);
    }
    GDExtensionPropertyInfo output{result_type, empty.bytes, empty.bytes, 0, hint.bytes, 6};
    GDExtensionClassMethodInfo m{};
    m.name = method.bytes; m.call_func = varcall; m.ptrcall_func = typedcall;
    m.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL | GDEXTENSION_METHOD_FLAG_STATIC;
    m.has_return_value = true; m.return_value_info = &output; m.return_value_metadata = meta(result_type);
    m.argument_count = count; m.arguments_info = arguments.data(); m.arguments_metadata = metadata.data();
    register_method(library, cls.bytes, &m);
}
void initialize(void*, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    Name cls("NativeMatchKernel"), parent("RefCounted"), size_name("size"), exp_name("exp");
    auto get_builtin = reinterpret_cast<GDExtensionInterfaceVariantGetPtrBuiltinMethod>(get_proc("variant_get_ptr_builtin_method"));
    auto get_utility = reinterpret_cast<GDExtensionInterfaceVariantGetPtrUtilityFunction>(get_proc("variant_get_ptr_utility_function"));
    array_size = get_builtin(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY, size_name.bytes, 3173160232);
    packed_int_size = get_builtin(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY, size_name.bytes, 3173160232);
    engine_exp = get_utility(exp_name.bytes, 2140049587);
    Name rng_class("RandomNumberGenerator"), randf_name("randf"), range_name("randi_range"), resize_name("resize");
    auto bind=reinterpret_cast<GDExtensionInterfaceClassdbGetMethodBind>(get_proc("classdb_get_method_bind"));
    auto tag=reinterpret_cast<GDExtensionInterfaceClassdbGetClassTag>(get_proc("classdb_get_class_tag"));
    rng_float=bind(rng_class.bytes,randf_name.bytes,191475506);rng_range=bind(rng_class.bytes,range_name.bytes,50157827);rng_tag=tag(rng_class.bytes);
    int_resize=get_builtin(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,resize_name.bytes,848867239);
    Name snapped_name("snappedf");
    engine_snapped=get_utility(snapped_name.bytes,92296394);
    float_resize=get_builtin(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,resize_name.bytes,848867239);
    Name pool_name("WorkerThreadPool"), wait_name("wait_for_group_task_completion"), get_state_name("get_state"), set_state_name("set_state");
    auto singleton=reinterpret_cast<GDExtensionInterfaceGlobalGetSingleton>(get_proc("global_get_singleton"));
    worker_pool=singleton(pool_name.bytes);
    wait_group=bind(pool_name.bytes,wait_name.bytes,1286410249);
    get_rng_state=bind(rng_class.bytes,get_state_name.bytes,3905245786);set_rng_state=bind(rng_class.bytes,set_state_name.bytes,1286410249);
    int64_size=get_builtin(GDEXTENSION_VARIANT_TYPE_PACKED_INT64_ARRAY,size_name.bytes,3173160232);
    scene_thread=std::this_thread::get_id();
    if (!worker_pool || !wait_group || !get_rng_state || !set_rng_state || !int64_size || !engine_snapped || !float_resize || !array_size || !packed_int_size || !engine_exp || !rng_float || !rng_range || !rng_tag || !int_resize) return;
    GDExtensionClassCreationInfo6 info{};
    info.is_abstract = true; info.is_exposed = true; info.free_instance_func = free_instance;
    register_class(library, cls.bytes, parent.bytes, &info);
    registered = true;
    const char *power_names[] = {"terms","form","variation","condition","morale","cohesion","armor","utility","ct","meta","tactic","step"};
    GDExtensionVariantType power_types[12];
    power_types[0] = GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY;
    for (int i=1;i<12;++i) power_types[i]=GDEXTENSION_VARIANT_TYPE_FLOAT;
    add_method(cls,"round_power",call,ptrcall,GDEXTENSION_VARIANT_TYPE_FLOAT,power_types,power_names,12);
    const char *duel_names[] = {"ours","theirs","contacts","powers","draw_a","draw_b","draw_kill","version"};
    GDExtensionVariantType duel_types[8] = {GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,GDEXTENSION_VARIANT_TYPE_FLOAT,GDEXTENSION_VARIANT_TYPE_FLOAT,GDEXTENSION_VARIANT_TYPE_FLOAT,GDEXTENSION_VARIANT_TYPE_INT};
    add_method(cls,"duel_packed",packed_duel_call,packed_duel_ptrcall,GDEXTENSION_VARIANT_TYPE_INT,duel_types,duel_names,8);
    const char *combat_names[]={"input","rng_id"};
    const GDExtensionVariantType combat_types[]={GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,GDEXTENSION_VARIANT_TYPE_INT};
    add_method(cls,"combat_round",combat_call,combat_ptrcall,GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,combat_types,combat_names,2);
    const char *buy_names[]={"input"};
    const GDExtensionVariantType buy_types[]={GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY};
    add_method(cls,"buy_batch",buy_call,buy_ptrcall,GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,buy_types,buy_names,1);
    const GDExtensionVariantType result_types[]={GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY};
    add_method(cls,"settle_numbers",result_call,result_ptrcall,GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,result_types,buy_names,1);
    const char *batch_names[]={"inputs","rng_ids","workers"};
    const GDExtensionVariantType batch_types[]={GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,GDEXTENSION_VARIANT_TYPE_PACKED_INT64_ARRAY,GDEXTENSION_VARIANT_TYPE_INT};
    add_method(cls,"combat_batch",batch_call,batch_ptrcall,GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,batch_types,batch_names,3);
}
void deinitialize(void*, GDExtensionInitializationLevel level) {
    if (level == GDEXTENSION_INITIALIZATION_SCENE && registered) { Name cls("NativeMatchKernel"); unregister_class(library, cls.bytes); registered = false; }
}
}
#if defined(_WIN32)
#define KERNEL_EXPORT __declspec(dllexport)
#else
#define KERNEL_EXPORT __attribute__((visibility("default")))
#endif
extern "C" KERNEL_EXPORT GDExtensionBool next_round_match_kernel_init(GDExtensionInterfaceGetProcAddress proc, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
    get_proc = proc; library = lib;
#define LOAD(variable, name) variable = reinterpret_cast<decltype(variable)>(proc(name)); if (!variable) return false
    LOAD(object_call,"object_method_bind_ptrcall");
    LOAD(get_instance,"object_get_instance_from_id");
    LOAD(cast_object,"object_cast_to");
    LOAD(int_write,"packed_int32_array_operator_index");
    LOAD(float_write,"packed_float64_array_operator_index");
    LOAD(int64_at,"packed_int64_array_operator_index_const");
    LOAD(native_group,"worker_thread_pool_add_native_group_task");
    if(!proc("global_get_singleton"))return false;
    LOAD(variant_type, "variant_get_type");
    LOAD(variant_destroy, "variant_destroy");
    LOAD(array_at, "packed_float64_array_operator_index_const");
    LOAD(packed_int_at, "packed_int32_array_operator_index_const");
    LOAD(name_new, "string_name_new_with_latin1_chars");
    LOAD(register_class, "classdb_register_extension_class6");
    LOAD(register_method, "classdb_register_extension_class_method");
    LOAD(unregister_class, "classdb_unregister_extension_class");
#undef LOAD
    auto getter = reinterpret_cast<GDExtensionInterfaceGetVariantGetInternalPtrFunc>(proc("variant_get_ptr_internal_getter"));
    auto constructor = reinterpret_cast<GDExtensionInterfaceGetVariantFromTypeConstructor>(proc("get_variant_from_type_constructor"));
    auto ptr_ctor = reinterpret_cast<GDExtensionInterfaceVariantGetPtrConstructor>(proc("variant_get_ptr_constructor"));
    auto ptr_dtor = reinterpret_cast<GDExtensionInterfaceVariantGetPtrDestructor>(proc("variant_get_ptr_destructor"));
    if (!getter || !constructor || !ptr_ctor || !ptr_dtor) return false;
    packed_ptr = getter(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY);
    float_ptr = getter(GDEXTENSION_VARIANT_TYPE_FLOAT);
    int_ptr = getter(GDEXTENSION_VARIANT_TYPE_INT);
    packed_int_ptr = getter(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);
    int64_ptr = getter(GDEXTENSION_VARIANT_TYPE_PACKED_INT64_ARRAY);if(!int64_ptr)return false;
    float_array_new=ptr_ctor(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY,0);
    float_array_destroy=ptr_dtor(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY);
    from_float_array=constructor(GDEXTENSION_VARIANT_TYPE_PACKED_FLOAT64_ARRAY);
    if(!float_array_new||!float_array_destroy||!from_float_array)return false;
    int_array_new=ptr_ctor(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY,0);
    int_array_destroy=ptr_dtor(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);
    from_int_array=constructor(GDEXTENSION_VARIANT_TYPE_PACKED_INT32_ARRAY);
    if(!int_array_new||!int_array_destroy||!from_int_array||!proc("classdb_get_method_bind")||!proc("classdb_get_class_tag")) return false;
    from_int = constructor(GDEXTENSION_VARIANT_TYPE_INT);
    from_float = constructor(GDEXTENSION_VARIANT_TYPE_FLOAT);
    name_destroy = ptr_dtor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    string_destroy = ptr_dtor(GDEXTENSION_VARIANT_TYPE_STRING);
    string_new = ptr_ctor(GDEXTENSION_VARIANT_TYPE_STRING, 0);
    if (!packed_ptr || !float_ptr || !int_ptr || !packed_int_ptr || !from_int || !from_float || !name_destroy || !string_destroy || !string_new || !proc("variant_get_ptr_builtin_method") || !proc("variant_get_ptr_utility_function")) return false;
    init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    init->userdata = nullptr; init->initialize = initialize; init->deinitialize = deinitialize;
    return true;
}
