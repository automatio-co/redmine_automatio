require_relative '../test_helper'

class AutomatioPagesTest < Redmine::IntegrationTest
  def setup
    ENV.delete('AUTOMATIO_API_KEY')
    Setting.plugin_redmine_automatio = { 'api_key' => 'test-key' }
  end

  def test_the_panel_is_only_for_people_who_may_use_it
    log_user('jsmith', 'jsmith')
    get '/issues/1'
    assert_select '#automatio', 0
    Project.find(1).enable_module!(:automatio)
    Role.find(1).add_permission!(:use_automatio)
    get '/issues/1'
    assert_select '#automatio form'
    assert_select 'script[src*=automatio]'
  end

  def test_the_saved_key_is_never_shown_and_stays_when_the_field_is_empty
    log_user('admin', 'admin')
    get '/settings/plugin/redmine_automatio'
    assert_response :success
    assert_not_includes response.body, 'test-key'
    post '/settings/plugin/redmine_automatio', params: { settings: { api_key: '' } }
    assert_equal 'test-key', RedmineAutomatio.api_key
    post '/settings/plugin/redmine_automatio', params: { settings: { api_key: ' new-key ' } }
    assert_equal 'new-key', RedmineAutomatio.api_key
    post '/settings/plugin/redmine_automatio', params: { settings: { api_key: '', forget: '1' } }
    assert_equal '', RedmineAutomatio.api_key
  end
end
