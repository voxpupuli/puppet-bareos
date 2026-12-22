# frozen_string_literal: true

require 'spec_helper'

describe 'bareos::webui_vue' do
  def config_file
    '/etc/bareos-webui-proxy/bareos-webui-proxy.ini'
  end

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }

      context 'with default values for all parameters' do
        it do
          is_expected.to compile.with_all_deps
          is_expected.to contain_class('bareos')
          is_expected.to contain_package('bareos-webui-vue')
            .with_tag(%w[bareos bareos_webui_vue])
          is_expected.to contain_package('bareos-webui-proxy')
            .that_notifies('Service[bareos-webui-proxy]')
          is_expected.to contain_service('bareos-webui-proxy')
            .with_ensure('running')
            .with_enable(true)
            .that_subscribes_to("Concat[#{config_file}]")
          is_expected.to contain_file('/etc/bareos-webui-proxy')
            .with_ensure('directory')
            .with_mode('0755')
            .with_owner('root')
            .with_group('bareos')
            .that_requires('Package[bareos-webui-proxy]')
          is_expected.to contain_concat(config_file)
            .with_mode('0640')
            .with_owner('root')
            .with_group('bareos')
          is_expected.to contain_concat__fragment('bareos webui_vue listen')
            .with_target(config_file)
            .with_content("# This file is managed by puppet\n[listen]\n")
          is_expected.to contain_bareos__webui_vue__director('bareos-dir')
            .with_address('localhost')
        end
      end

      context 'with listen settings' do
        let(:params) do
          {
            listen_address: '127.0.0.1',
            listen_port: 9105,
            log_level: 'debug',
            session_idle_timeout_minutes: 15,
            session_absolute_lifetime_hours: 4,
            max_unauthenticated_connections: 10,
          }
        end

        it do
          is_expected.to compile.with_all_deps
          is_expected.to contain_concat__fragment('bareos webui_vue listen')
            .with_content(%r{^\[listen\]$})
            .with_content(%r{^address = 127\.0\.0\.1$})
            .with_content(%r{^port = 9105$})
            .with_content(%r{^log_level = debug$})
            .with_content(%r{^session_idle_timeout_minutes = 15$})
            .with_content(%r{^session_absolute_lifetime_hours = 4$})
            .with_content(%r{^max_unauthenticated_connections = 10$})
        end
      end

      context 'with directors configured' do
        let(:params) do
          {
            manage_local_dir: false,
            directors: {
              'site-b' => {
                address: 'dr.example.org',
                director_name: 'bareos-dir',
              },
            },
          }
        end

        it do
          is_expected.to compile.with_all_deps
          is_expected.not_to contain_bareos__webui_vue__director('bareos-dir')
          is_expected.to contain_bareos__webui_vue__director('site-b')
            .with_address('dr.example.org')
            .with_director_name('bareos-dir')
        end
      end

      context 'without managing packages and services' do
        let(:params) do
          {
            manage_package: false,
            manage_service: false,
          }
        end

        it do
          is_expected.to compile.with_all_deps
          is_expected.not_to contain_package('bareos-webui-vue')
          is_expected.not_to contain_package('bareos-webui-proxy')
          is_expected.not_to contain_service('bareos-webui-proxy')
          is_expected.to contain_concat(config_file)
        end
      end
    end
  end
end
