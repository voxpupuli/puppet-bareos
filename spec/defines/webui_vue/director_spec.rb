# frozen_string_literal: true

require 'spec_helper'

describe 'bareos::webui_vue::director' do
  def fragment
    'bareos webui_vue director site-b'
  end

  let(:title) { 'site-b' }

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }

      context 'with default values for all parameters' do
        it do
          is_expected.to compile.with_all_deps
          is_expected.to contain_class('bareos::webui_vue')
          is_expected.to contain_concat__fragment(fragment)
            .with_target('/etc/bareos-webui-proxy/bareos-webui-proxy.ini')
            .with_content("\n[site-b]\n")
            .with_tag(%w[bareos bareos_webui_vue])
        end
      end

      context 'with connection settings' do
        let(:params) do
          {
            address: 'dr.example.org',
            port: 9102,
            director_name: 'bareos-dir',
            tls_psk_disable: true,
          }
        end

        it do
          is_expected.to compile.with_all_deps
          is_expected.to contain_concat__fragment(fragment)
            .with_content(%r{^\[site-b\]$})
            .with_content(%r{^address = dr\.example\.org$})
            .with_content(%r{^port = 9102$})
            .with_content(%r{^director_name = bareos-dir$})
            .with_content(%r{^tls_psk_disable = yes$})
            .without_content(%r{pam_console})
        end
      end

      context 'with PAM console settings' do
        let(:params) do
          {
            tls_psk_disable: false,
            pam_console_name: 'PamConsole',
            pam_console_password: 'se;cr#et"with\\backslash',
          }
        end

        it do
          is_expected.to compile.with_all_deps
          is_expected.to contain_concat__fragment(fragment)
            .with_content(%r{^tls_psk_disable = no$})
            .with_content(%r{^pam_console_name = PamConsole$})
            .with_content(%r{^pam_console_password = "se;cr#et\\"with\\\\backslash"$})
        end
      end

      context 'with ensure absent' do
        let(:params) { { ensure: 'absent' } }

        it do
          is_expected.to compile.with_all_deps
          is_expected.not_to contain_concat__fragment(fragment)
        end
      end

      context 'with only one of the PAM console settings' do
        let(:params) { { pam_console_name: 'PamConsole' } }

        it { is_expected.to compile.and_raise_error(%r{have to be set together}) }
      end

      context 'with PAM console settings and TLS-PSK disabled' do
        let(:params) do
          {
            tls_psk_disable: true,
            pam_console_name: 'PamConsole',
            pam_console_password: 'secret',
          }
        end

        it { is_expected.to compile.and_raise_error(%r{tls_psk_disable is not allowed}) }
      end

      ['listen', 'with#comment', 'with;comment', 'with]bracket', ' padded'].each do |name|
        context "with the invalid title '#{name}'" do
          let(:title) { name }

          it { is_expected.to compile.and_raise_error(%r{Invalid name for a Bareos WebUI Director}) }
        end
      end
    end
  end
end
