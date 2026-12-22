# @summary Manage the Vue-based Bareos WebUI
#
# Manage the Vue-based Bareos WebUI, which replaces the PHP WebUI (`bareos::webui`). It consists
# of a static bundle served by Apache and the bareos-webui-proxy service, which forwards the
# requests of the WebUI to the Bareos Directors. This class installs both packages, manages the
# proxy service and its configuration. Automatically included when a
# `bareos::webui_vue::director` resource is defined.
#
# The Apache configuration is shipped and enabled by the bareos-webui-vue package and is not
# managed by this class.
#
# @param manage_service
#   Whether puppet should manage the bareos-webui-proxy service
# @param manage_package
#   Whether puppet should install the packages
# @param package_name
#   Name of the packages which should be installed
# @param package_ensure
#   Package version to be installed
# @param service_name
#   Name of the proxy service
# @param service_ensure
#   Service state which should be ensured
# @param service_enable
#   Whether puppet should enable the proxy service
# @param config_dir
#   Directory of the proxy configuration. The proxy only reads its configuration from
#   `/etc/bareos-webui-proxy` unless it is started with `--config`.
# @param listen_address
#   Address the proxy binds to
#
#   Bareos Default: localhost
# @param listen_port
#   Port the proxy listens on. The Apache configuration shipped with the package expects
#   the proxy on port 9104.
#
#   Bareos Default: 9104
# @param log_level
#   Minimum log level
#
#   Bareos Default: info
# @param session_idle_timeout_minutes
#   Minutes of inactivity before a session is invalidated
#
#   Bareos Default: 30
# @param session_absolute_lifetime_hours
#   Maximum session lifetime in hours regardless of activity
#
#   Bareos Default: 8
# @param max_unauthenticated_connections
#   Maximum concurrent connections that have not yet completed login
#
#   Bareos Default: 100
# @param manage_local_dir
#   Setup the Director running on localhost
# @param local_dir_name
#   Name of the Director running on localhost
# @param directors
#   Hash of `bareos::webui_vue::director` resources to create
#
class bareos::webui_vue (
  Boolean $manage_service                               = $bareos::manage_service,
  Boolean $manage_package                               = $bareos::manage_package,
  Variant[String[1], Array[String[1]]] $package_name    = $bareos::webui_vue_package_name,
  String $package_ensure                                = $bareos::package_ensure,
  String[1] $service_name                               = $bareos::webui_vue_service_name,
  String $service_ensure                                = $bareos::service_ensure,
  Boolean $service_enable                               = $bareos::service_enable,
  Stdlib::Absolutepath $config_dir                      = $bareos::config_dir_webui_vue,
  Optional[Stdlib::Host] $listen_address                = undef,
  Optional[Stdlib::Port] $listen_port                   = undef,
  Optional[Enum['debug', 'info', 'warn', 'error']] $log_level = undef,
  Optional[Integer[1]] $session_idle_timeout_minutes    = undef,
  Optional[Integer[1]] $session_absolute_lifetime_hours = undef,
  Optional[Integer[1]] $max_unauthenticated_connections = undef,
  Boolean $manage_local_dir                             = true,
  Bareos::Resource $local_dir_name                      = 'bareos-dir',
  Hash[String[1], Hash] $directors                      = {},
) inherits bareos {
  $config_file = "${config_dir}/bareos-webui-proxy.ini"

  if $manage_package {
    package { $package_name:
      ensure => $package_ensure,
      tag    => ['bareos', 'bareos_webui_vue'],
    }

    # the group of the configuration is created by the packages
    Package[$package_name] -> File[$config_dir]
    Package[$package_name] -> Concat[$config_file]
  }

  if $manage_service {
    service { $service_name:
      ensure    => $service_ensure,
      enable    => $service_enable,
      subscribe => Concat[$config_file],
      tag       => ['bareos', 'bareos_webui_vue'],
    }

    if $manage_package {
      Package[$package_name] ~> Service[$service_name]
    }
  }

  # The proxy refuses to start if the configuration file is accessible by others, writable by
  # the group, or if its directory is writable by anyone but the owner.
  file { $config_dir:
    ensure  => directory,
    purge   => true,
    recurse => true,
    force   => true,
    mode    => '0755',
    owner   => 'root',
    group   => $bareos::file_group,
    tag     => ['bareos', 'bareos_webui_vue'],
  }

  concat { $config_file:
    ensure  => present,
    mode    => '0640',
    owner   => 'root',
    group   => $bareos::file_group,
    require => File[$config_dir],
    tag     => ['bareos', 'bareos_webui_vue'],
  }

  concat::fragment { 'bareos webui_vue listen':
    target  => $config_file,
    order   => '01',
    content => template('bareos/webui_vue_listen.erb'),
    tag     => ['bareos', 'bareos_webui_vue'],
  }

  if $manage_local_dir {
    bareos::webui_vue::director { $local_dir_name:
      address => 'localhost',
    }
  }

  $directors.each |String $director_name, Hash $director_params| {
    bareos::webui_vue::director { $director_name:
      * => $director_params,
    }
  }
}
