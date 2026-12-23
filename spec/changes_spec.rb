# frozen_string_literal: true

require 'spec_helper'

describe 'Zabbix agent options' do
  step_into :zabbix_agent
  platform 'ubuntu', '24.04'

  context 'when locally managed' do
    recipe do
      zabbix_agent 'custom' do
        etc_dir '/srv/zabbix'
        config_overrides 'Server' => %w(a b), 'ServerActive' => %w(c d), 'Alias' => %w(a:x b:y),
                         'AllowRoot' => false, 'Include' => nil
        config_mode '0640'
        config_group 'zabbix'
        package_version '7.0.20'
        manage_repository false
        manage_user false
        manage_service false
        purge_user_parameters true
      end
    end

    let(:config) { '/srv/zabbix/zabbix_agentd.conf' }
    it { is_expected.to create_directory('/srv/zabbix/scripts') }
    it { is_expected.not_to add_apt_repository('zabbix') }
    it { is_expected.not_to create_user('zabbix') }
    it { is_expected.not_to start_service('zabbix-agent') }
    it { is_expected.to install_package('zabbix-agent').with(version: '7.0.20') }
    it { is_expected.to create_template(config).with(mode: '0640', group: 'zabbix') }
    it { is_expected.to delete_file('/srv/zabbix/zabbix_agentd.d/user_params.conf') }
    it { is_expected.to render_file(config).with_content(/^Server=a,b$/) }
    it { is_expected.to render_file(config).with_content(/^ServerActive=c,d$/) }
    it { is_expected.to render_file(config).with_content(/^Alias=a:x\s+Alias=b:y$/) }
    it { is_expected.to render_file(config).with_content(/^AllowRoot=0$/) }
    it { is_expected.to render_file(config).with_content(/^ListenPort=10050$/) }
    it { is_expected.not_to render_file(config).with_content(/^Include=/) }
  end

  context 'with shared paths' do
    recipe do
      zabbix_agent 'obsolete' do
        manage_repository false
        purge_directories false
        action :remove
      end
    end

    it { is_expected.not_to remove_apt_repository('zabbix') }
    it { is_expected.not_to delete_directory('/etc/zabbix') }
    it { is_expected.to delete_file('/etc/zabbix/zabbix_agentd.conf') }
  end

  context 'with localised ACLs' do
    platform 'windows', '2019'
    recipe do
      zabbix_agent 'localised' do
        install_method 'skip'
        windows_read_principal 'Todos'
        service_name 'CustomAgent'
      end
    end

    it { is_expected.to start_service('CustomAgent').with(service_name: 'CustomAgent') }
    it 'sets the selected principal and avoids the Unix root account' do
      dir = chef_run.directory('C:/ProgramData/zabbix/scripts')
      expect(dir.owner).not_to eq('root')
      expect(dir.rights.first[:principals]).to include('Todos')
    end
  end
end
