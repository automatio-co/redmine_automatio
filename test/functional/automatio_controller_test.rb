require_relative '../test_helper'

class AutomatioControllerTest < Redmine::ControllerTest
  INTENT = 'a' * 32

  def setup
    ENV.delete('AUTOMATIO_API_KEY')
    Setting.plugin_redmine_automatio = { 'api_key' => 'test-key' }
    Project.find(1).enable_module!(:automatio)
    Role.find(1).add_permission!(:use_automatio)
    @client = RedmineAutomatio::Client.any_instance
    @request.session[:user_id] = 2 # A manager of project 1.
  end

  def ask(params = {})
    post :ask, params: { id: 1, text: 'Which version fixes this?', intent: INTENT, kind: 'research' }.merge(params)
    response.parsed_body
  end

  def test_a_job_is_started_and_read
    @client.expects(:start).with { |goal, key| goal.include?('Which version') && goal.exclude?(Issue.find(1).subject) && key =~ /\A\h{64}\z/ }
           .returns('jobId' => 'job-1')
    ref = ask['ref']
    @client.expects(:job).with('job-1').returns('status' => 'running')
    post :look, params: { id: 1, ref: ref }
    assert_equal({ 'running' => true }, response.parsed_body)

    @client.expects(:job).with('job-1').returns('status' => 'completed', 'result' => "**Yes** <script>x</script> [a](https://a.test)")
    post :look, params: { id: 1, ref: ref }
    assert_match %r{<strong>Yes</strong>}, response.parsed_body['html']
    assert_no_match(/<script/, response.parsed_body['html'])
  end

  def test_the_issue_goes_along_only_when_asked
    @client.expects(:start).with { |goal, _| goal.include?(Issue.find(1).subject) }.returns('jobId' => 'job-1')
    assert ask(with_issue: '1')['ref']
  end

  def test_nobody_reads_the_job_of_somebody_else
    @client.stubs(:start).returns('jobId' => 'job-1')
    ref = ask['ref']
    @client.expects(:job).never
    post :look, params: { id: 3, ref: ref }
    assert_response :forbidden
    post :look, params: { id: 1, ref: 'made-up' }
    assert_response :forbidden
    @request.session[:user_id] = 1
    post :look, params: { id: 1, ref: ref }
    assert_response :forbidden
  end

  def test_the_permission_and_the_module_are_needed
    @client.expects(:start).never
    Role.find(1).remove_permission!(:use_automatio)
    ask
    assert_response :forbidden
    Role.find(1).add_permission!(:use_automatio)
    Project.find(1).disable_module!(:automatio)
    ask
    assert_response :forbidden
  end

  def test_refusals_are_shown
    @client.expects(:start).raises(RedmineAutomatio::Client::Error.new('No credits left.', 402))
    assert_equal({ 'error' => 'No credits left.', 'again' => false }, ask)
    assert_equal I18n.t(:automatio_empty), ask(text: ' ')['error']
  end

  def test_only_an_admin_checks_the_key
    post :check
    assert_response :forbidden
    @request.session[:user_id] = 1
    @client.expects(:check_key).returns({})
    post :check
    assert_equal I18n.t(:automatio_key_works), flash[:notice]
  end
end
