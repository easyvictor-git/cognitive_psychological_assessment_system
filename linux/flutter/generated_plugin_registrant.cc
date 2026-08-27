//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <audioplayers_linux/audioplayers_linux_plugin.h>
#include <epstudio_base_flutter/e_p_studio_base_flutter_plugin.h>
#include <epstudio_da_flutter/e_p_studio_d_a_flutter_plugin.h>
#include <epstudio_server_flutter/e_p_studio_server_flutter_plugin.h>
#include <file_selector_linux/file_selector_plugin.h>
#include <gtk/gtk_plugin.h>
#include <url_launcher_linux/url_launcher_plugin.h>

void fl_register_plugins(FlPluginRegistry* registry) {
  g_autoptr(FlPluginRegistrar) audioplayers_linux_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "AudioplayersLinuxPlugin");
  audioplayers_linux_plugin_register_with_registrar(audioplayers_linux_registrar);
  g_autoptr(FlPluginRegistrar) epstudio_base_flutter_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "EPStudioBaseFlutterPlugin");
  e_p_studio_base_flutter_plugin_register_with_registrar(epstudio_base_flutter_registrar);
  g_autoptr(FlPluginRegistrar) epstudio_da_flutter_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "EPStudioDAFlutterPlugin");
  e_p_studio_d_a_flutter_plugin_register_with_registrar(epstudio_da_flutter_registrar);
  g_autoptr(FlPluginRegistrar) epstudio_server_flutter_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "EPStudioServerFlutterPlugin");
  e_p_studio_server_flutter_plugin_register_with_registrar(epstudio_server_flutter_registrar);
  g_autoptr(FlPluginRegistrar) file_selector_linux_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "FileSelectorPlugin");
  file_selector_plugin_register_with_registrar(file_selector_linux_registrar);
  g_autoptr(FlPluginRegistrar) gtk_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "GtkPlugin");
  gtk_plugin_register_with_registrar(gtk_registrar);
  g_autoptr(FlPluginRegistrar) url_launcher_linux_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "UrlLauncherPlugin");
  url_launcher_plugin_register_with_registrar(url_launcher_linux_registrar);
}
