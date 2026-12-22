# @summary Manage a Director for use with the Vue-based Bareos WebUI
#
# Configures a Director the bareos-webui-proxy connects to. The title is shown as a selectable
# Director in the login form of the WebUI and is used as the name of the Director, unless
# `director_name` is set.
#
# @param ensure
#   present or absent the Director section.
# @param address
#   Hostname or IP address of the Bareos Director
#
#   Bareos Default: localhost
# @param port
#   Port the Bareos Director listens on
#
#   Bareos Default: 9101
# @param director_name
#   Real name of the Director as announced in its greeting banner. Set this when the title
#   differs from the name of the Director.
#
#   Bareos Default: the name of the section
# @param tls_psk_disable
#   Disable TLS-PSK for the connection to this Director. Required for Director consoles with
#   `TLS Enable = no`. Not allowed with the PAM console settings.
#
#   Bareos Default: no
# @param pam_console_name
#   Name of the Director Console resource used for PAM authentication. Has to be set together
#   with `pam_console_password`.
#
#   Bareos Default: not set
# @param pam_console_password
#   Password of the Director Console resource used for PAM authentication. Users log in with
#   their own PAM credentials and do not need to know this password.
#
#   Bareos Default: not set
#
define bareos::webui_vue::director (
  Enum['present', 'absent'] $ensure = present,
  Optional[Stdlib::Host] $address = undef,
  Optional[Stdlib::Port] $port = undef,
  Optional[Bareos::Resource] $director_name = undef,
  Optional[Boolean] $tls_psk_disable = undef,
  Optional[Bareos::Resource] $pam_console_name = undef,
  Optional[String[1]] $pam_console_password = undef,
) {
  include bareos::webui_vue

  # section names can not be quoted, "#" and ";" would start a comment
  if $title !~ Pattern[/\A[^\[\]#;\s]([^\[\]#;\n]*[^\[\]#;\s])?\z/] or $title == 'listen' {
    fail("Invalid name for a Bareos WebUI Director: '${title}'")
  }

  if ($pam_console_name =~ Undef) != ($pam_console_password =~ Undef) {
    fail('pam_console_name and pam_console_password have to be set together')
  }

  if $pam_console_name and $tls_psk_disable {
    fail('tls_psk_disable is not allowed with the PAM console settings')
  }

  if $ensure == 'present' {
    concat::fragment { "bareos webui_vue director ${title}":
      target  => $bareos::webui_vue::config_file,
      order   => '10',
      content => template('bareos/webui_vue_director.erb'),
      tag     => ['bareos', 'bareos_webui_vue'],
    }
  }
}
