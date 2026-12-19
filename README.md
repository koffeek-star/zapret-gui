# zapret-gui

Лёгкий GUI на **Quickshell** для [`zapret-discord-youtube`](https://github.com/kartavkun/zapret-discord-youtube) на NixOS с мгновенным переключением стратегий без `nixos-rebuild`.

## Возможности

- Запуск, остановка и перезапуск `zapret-discord-youtube.service`.
- Переключение автозапуска при загрузке (через флаг `/var/lib/zapret-discord-youtube/no-autostart`, т.к. `/etc/systemd` на NixOS read-only).
- Мгновенная смена стратегии из `$ZAPRET_BASE/configs` (24 пресета Flowseal) с поиском и двойным кликом.
- Переключатели **Game Filter** (`off` / `all` / `tcp` / `udp`), **YouTube WS** (`ws-disorder` / `ws-disorder2` / `ws-fake` / `disabled`) и **IPv6**.
- Редактирование пользовательских списков (`list-general-user.txt`, `list-exclude-user.txt`, `ipset-exclude-user.txt`).
- Просмотр логов `journalctl -u zapret-discord-youtube.service` и кнопка запуска `zapret-test-strategies` в `kitty --hold`.
- Индикатор активного `tun*`-интерфейса (предупреждение о возможном конфликте с Happ TUN).
- Подхватывает цвета, шрифт и скругления из `~/.config/serpantinum/settings.json` (если файла нет — использует встроенную палитру Catppuccin Mocha).
- Toggle-запуск: повторный вызов `zapret-gui` закрывает окно (`Escape` тоже закрывает).

## Как это работает

`module.nix` переводит юнит `zapret-discord-youtube.service` на чтение сгенерированного конфига `ZAPRET_CONFIG=/var/lib/zapret-discord-youtube/config`, который собирается в `ExecStartPre` утилитой `zapret-ctl sync-config` из выбранной стратегии и актуального `$ZAPRET_BASE`.

Правило Polkit разрешает локальным пользователям из группы `wheel` запускать `zapret-ctl` и `zapret-test-strategies` через `pkexec` без ввода пароля.

## Подключение в NixOS Flake

```nix
{
  inputs = {
    zapret-discord-youtube = {
      url = "github:kartavkun/zapret-discord-youtube";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zapret-gui = {
      url = "github:koffeek-star/zapret-gui";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, zapret-discord-youtube, zapret-gui, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        zapret-discord-youtube.nixosModules.default
        zapret-gui.nixosModules.default
        {
          services.zapret-discord-youtube = {
            enable = true;
            configName = "general (ALT)";
            testTools.enable = true;
          };
        }
      ];
    };
  };
}
```

После `nixos-rebuild switch` запустите `zapret-gui` (или выберите `Zapret` в лаунчере / повесьте на хоткей, например `Super + Z` в Hyprland).

## Файлы

- `zapret-ctl.py` — CLI-бэкенд (Python 3, без внешних зависимостей).
- `shell.qml` — интерфейс на Quickshell.
- `default.nix` — сборка `zapret-ctl`, `zapret-gui` и `.desktop`-файла.
- `module.nix` — NixOS-модуль (`ZAPRET_CONFIG`, `StateDirectory`, автозапуск, Polkit).
- `flake.nix` — standalone-флейк.
