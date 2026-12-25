# Aspia Host 2.7 — полностью скрытая версия (шаблон)

Тихая сборка **Aspia Host 2.7** для Windows:

* установка **по одному клику без GUI** (нет мастера и лицензии, только UAC);
* **нет значка в трее**, **нет окон** при подключении, **нет диалога подтверждения** (подключение принимается автоматически);
* **нет ярлыков** в «Пуск» и на рабочем столе — приложение не находится через поиск;
* **скрыто из списка установленных приложений** (`ARPSYSTEMCOMPONENT=1`);
* ваш конфиг можно **зашить прямо в MSI** — при установке он применится автоматически.

> В этом репозитории **нет** чьего-либо личного конфига, паролей или ключей. Вы подкладываете свой `aspia-host-config.json` сами.

---

## Содержимое

| Файл | Назначение |
|---|---|
| `source/host/ui/host_main.cc`, `main_window.cc` | правки «скрытого» хоста (нет трея, нет окон, авто-подтверждение) |
| `installer/host-silent.wxs` | MSI **без** встроенного конфига: читает `aspia-host-config.json` рядом с MSI |
| `installer/host-silent-embedded.wxs` | MSI **со встроенным** `aspia-host-config.json` |
| `installer/build-silent.bat` | сборка MSI (сам выбирает режим по наличию `aspia-host-config.json`) |
| `installer/version.wxi`, `translations/host.en-us.wxl` | версия и строки установщика |
| `CMakeLists.txt`, `CMakePresets.json`, `vcpkg.json`, `cmake/`, `source/` | исходники и сборка Aspia 2.7 |

---

## Как зашить свой конфиг и получить установщик с ним

### Шаг 1. Подготовить `aspia-host-config.json`

Это конфиг в формате **Aspia 2.7** (JSON, строковые значения):

```json
{
    "RouterEnabled": "true",
    "RouterAddress": "malkiba.online",
    "RouterPort": "2000",
    "RouterPublicKey": "<публичный ключ роутера>",
    "SeedKey": "<ваш seed key>",
    "TcpPort": "8070",
    "ConnConfirm": "false",
    "ConnConfirmNoUserAction": "0",
    "AutoConnConfirmInterval": "0",
    "OneTimePassword": "true",
    "OneTimePasswordLength": "8",
    "OneTimePasswordCharacters": "4",
    "OneTimePasswordExpire": "300000",
    "PasswordProtection": "true",
    "PasswordHash": "<hex SHA-256 пароля + соли>",
    "PasswordHashSalt": "<hex соли>",
    "ApplicationShutdownDisabled": "false",
    "AutoUpdateEnabled": "true",
    "UpdateCheckFrequency": "7",
    "UpdateServer": "https://update.aspia.net",
    "PreferredVideoCapturer": "0",
    "Users": {
        "1": {
            "Name": "vadim",
            "Group": "4096",
            "Sessions": "31",
            "Flags": "1",
            "Salt": "<hex соли пользователя>",
            "Verifier": "<hex SRP-верификатора>"
        },
        "size": "1"
    }
}
```

Поля `PasswordHash`, `PasswordHashSalt`, `Users.*.Salt`, `Users.*.Verifier` можно взять из уже работающего хоста:
- на целевой машине: `C:\ProgramData\Aspia\host.json` (или экспорт `aspia_host.exe --export=host.json --silent` от администратора);
- либо сгенерировать заново через `aspia_host.exe --config`.

Просто скопируйте готовый `host.json` и переименуйте в `aspia-host-config.json`.

### Шаг 2. Собрать бинарники Aspia Host 2.7 (один раз)

Нужны **Visual Studio 2022 Build Tools + Windows SDK + Git + PowerShell** (vcpkg подтянет Qt 5.15 и зависимости сам).

```bat
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
cd /d <папка_репозитория>

cmake --preset ninja-multi-vcpkg-ci
cmake --build builds\ninja-multi-vcpkg-ci --config Release --target aspia_host aspia_host_service aspia_desktop_agent aspia_file_transfer_agent
```

После этого в `builds\ninja-multi-vcpkg-ci\Release\` появятся:
`aspia_host.exe`, `aspia_host_service.exe`, `aspia_desktop_agent.exe`, `aspia_file_transfer_agent.exe`, `aspia_host_core.dll`.

> При первом запуске `cmake --preset` vcpkg собирает Qt 5.15 из исходников — это может занять 30–60 минут. Повторные сборки — несколько минут.

### Шаг 3. Зашить конфиг и получить MSI

**Положите ваш `aspia-host-config.json` в папку `installer\` рядом с `build-silent.bat`, затем:**

```bat
cd /d <папка_репозитория>\installer
build-silent.bat
```

Скрипт обнаружит конфиг, выберет `host-silent-embedded.wxs` и создаст:

**`installer\aspia-host-2.7.0-silent-with-config.msi`**

Этот MSI уже содержит ваш конфиг: при клике он ставится без мастера, выполняет
`aspia_host.exe --import="...\aspia-host-config.json" --silent` от SYSTEM **до старта службы** `aspia-host-service`, и хост сразу выходит на роутер с вашими пользователями и паролями.

**Если конфига нет** — скрипт соберёт чистый `aspia-host-2.7.0-silent.msi`. Тогда положите `aspia-host-config.json` **в ту же папку, откуда запускаете MSI**, и он будет подхвачен при установке (или не кладите вообще — хост установится без настроек).

### Альтернатива: не пересобирать MSI

Можно взять чистый `aspia-host-2.7.0-silent.msi` и просто положить рядом `aspia-host-config.json` перед запуском установки. Внешний конфиг имеет приоритет при импорте.

---

## Принцип скрытия в системе

| Уровень | Механизм | Эффект |
|---|---|---|
| Установщик | в `host-silent*.wxs` удалена секция `<UI>` | по клику нет мастера, лицензии, выбора папки — только UAC |
| Установщик | `<Property Id="ARPSYSTEMCOMPONENT" Value="1" />` | запись не показывается в «Параметры → Приложения» и «Программы и компоненты» |
| Установщик | удалены `ProgramMenuShortcut`, `DesktopShortcut`, `DISABLEADVTSHORTCUTS=1` | нет ярлыков в «Пуск» и на рабочем столе → не находится поиском Windows |
| Хост | `host_main.cc`: всегда `hideToTray()` | окно не показывается даже при ручном запуске `aspia_host.exe` |
| Хост | `main_window.cc`: не создаётся `QSystemTrayIcon` | нет значка в трее |
| Хост | не создаётся `NotifierWindow`, не показывается чат | нет окон при подключении клиента |
| Хост | `onConnectConfirmationRequest()` сразу `accept = true` | нет диалога подтверждения подключения |

**Что остаётся заметным:** служба `aspia-host-service` в `services.msc`, процессы `aspia_host*.exe` в Диспетчере задач, папка `C:\Program Files\Aspia\Host`, данные в `C:\ProgramData\Aspia`, сетевые подключения к роутеру и порт 8070 в `netstat`.

---

## Как удалить с ПК

### Способ 1 — через MSI (рекомендуемый)

Даже будучи скрытым из списка программ, MSI остаётся зарегистрированным в системе и удаляется командой:

```cmd
msiexec /x "aspia-host-2.7.0-silent-with-config.msi" /qn
```

Если файла MSI нет под рукой, найдите `ProductCode` по `UpgradeCode`:

```powershell
Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
              'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall' |
  ForEach-Object { Get-ItemProperty $_.PSPath } |
  Where-Object { $_.UpgradeCode -eq '{B460F717-1546-4FFC-9EDE-B21FD07E07CB}' } |
  Select-Object DisplayName, PSChildName
```

Затем:
```cmd
msiexec /x {найденный_PSChildName} /qn
```

### Способ 2 — вручную (если MSI-запись недоступна)

От имени администратора:

```cmd
sc stop aspia-host-service
sc delete aspia-host-service
taskkill /F /IM aspia_host.exe /IM aspia_host_service.exe /IM aspia_desktop_agent.exe /IM aspia_file_transfer_agent.exe
rmdir /S /Q "C:\Program Files\Aspia\Host"
rmdir /S /Q "C:\ProgramData\Aspia"
rmdir /S /Q "%APPDATA%\Aspia"
```

При желании удалите `HKCU\SOFTWARE\Aspia Host` и `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{ProductCode}`.

---

## Лицензия

Оригинальный проект Aspia — GNU GPL v3. См. `LICENSE.md`.
