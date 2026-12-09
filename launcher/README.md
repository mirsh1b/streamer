# NEXT ROUND Launcher

Windows x64, отдельный Godot 4.7.2 проект в launcher/app. Игровые сохранения остаются в стандартном user:// NEXT ROUND, не в каталоге лаунчера.
- Сборка лаунчера: workflow Windows launcher, артефакт NextRoundLauncher.exe и prerelease.
- Игровой канал Stable: отдельный workflow после успешного Godot validation на main. Только проверенный коммит; файлы EXE/PCK и manifest.json с SHA-256.
- Автопроверка при открытии и раз в минуту; обновление и запуск по кнопке. Не требует аккаунта FACEIT.
- Папка версий: user://versions/<commit>. Скачивание .part, проверка SHA-256, переключение current.json только после проверки двух файлов, previous current.bak.
- Windows exe не подписан. Не отключайте защиту ОС. Лаунчер не собирает персональные данные.
- Preview: godot --path launcher/app -- --preview (реальный кадр сохраняется в user://launcher-preview.png).
- Изолированный тест: временная XDG_DATA_HOME, NR_LAUNCHER_TEST=1, godot --headless --path launcher/app --script res://test_updater.gd.
