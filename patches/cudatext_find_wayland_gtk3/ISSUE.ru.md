# CudaText GTK3 Wayland: предупреждение Gtk-CRITICAL при скрытии панели поиска

* CudaText: 1.242.1.5, `master` `88d80f344`, x86_64 Linux
* FPC: 3.3.1-22821-g51479bbf75 (trunk)
* Lazarus: 5.99 (trunk), GTK3
* GTK: 3.24.52, native Wayland

## Суть

В native Wayland при скрытии встроенной панели поиска возникает
предупреждение `Gtk-CRITICAL` от `gtk_window_get_window_type`: LCL GTK3
разыменовывает нулевое GTK-окно для формы с родителем (parented form).

## Как повторить

1. Запустить CudaText 1.242.1.5, собранный с GTK3, в native Wayland-сеансе.
2. Нажать `Ctrl+F`, чтобы показать панель поиска.
3. Нажать `Esc`, чтобы скрыть её.
4. Снова нажать `Ctrl+F` и повторять цикл показа/скрытия.

## Ожидалось

Панель поиска показывается и скрывается без предупреждений GTK.

## Фактически

В лог пишется:

```text
(cudatext:...): Gtk-CRITICAL **: ...: gtk_window_get_window_type: assertion 'GTK_IS_WINDOW (window)' failed
```

## Причина

`TGtk3WSCustomForm.ShowHide` в `lcl/interfaces/gtk3/gtk3wsforms.pp`
устанавливает локальную переменную `AWindow` в `nil`, если виджет формы не
является `GtkWindow`. У формы с родителем (панель поиска встроена через
`Parent := PanelMain`) именно такой виджет, но Wayland-ветка скрытия
обращается к `AWindow^.get_window_type` без проверки на `nil`.

## Предлагаемое исправление

Не патчить LCL в `/opt`: переопределить
`TWinControl.DoSendShowHideToInterface` в `TfmFind` и на GTK3 Wayland при
скрытии напрямую скрывать GTK-виджет формы с родителем, сохраняя закрытие
меню, снятие capture и пакетное обновление. Путь показа и не-Wayland пути
не меняются.

Патч: `PATCH.diff` в этом каталоге.
