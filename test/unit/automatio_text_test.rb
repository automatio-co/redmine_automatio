require_relative '../test_helper'

class AutomatioTextTest < ActiveSupport::TestCase
  def test_a_comment_in_textile
    markdown = "## Answer\n\n**Yes**, see [the page](https://a.test/x).\n\n- one\n  - two **three**\n1. first"
    assert_equal markdown, RedmineAutomatio::Text.for_comment(markdown, 'common_mark')
    assert_equal "h2. Answer\n\n*Yes*, see \"the page\":https://a.test/x.\n\n* one\n** two *three*\n# first",
                 RedmineAutomatio::Text.for_comment(markdown, 'textile')
  end

  def test_a_comment_runs_no_macro
    %w[common_mark textile].each do |formatting|
      comment = RedmineAutomatio::Text.for_comment('See {{include(Wiki)}} and {{{{toc}}}}.', formatting)
      assert_not_includes comment, '{{'
      assert_includes comment, 'include(Wiki)'
    end
  end

  def test_the_words_of_a_refusal
    client = RedmineAutomatio::Client.new('k')
    client.stubs(:send_request).returns(stub(code: '402', body: '{"error":"No credits.","remedy":{"action":"Add some."}}', is_a?: false))
    error = assert_raises(RedmineAutomatio::Client::Error) { client.check_key }
    assert_equal 'No credits. Add some.', error.message
    assert_not error.passes?
    error = assert_raises(RedmineAutomatio::Client::Error) { RedmineAutomatio::Client.new('').check_key }
    assert_equal I18n.t(:automatio_no_key), error.message
  end

  def test_the_key_goes_to_automatio_only
    ENV['AUTOMATIO_BASE_URL'] = 'https://elsewhere.test'
    client = RedmineAutomatio::Client.new('k')
    answer = stub(code: '200', body: '{}')
    answer.stubs(:is_a?).with(Net::HTTPSuccess).returns(true)
    client.expects(:send_request).with { |_, uri, _| uri.to_s == 'https://automatio.ai/api/v1/me' }.returns(answer)
    assert_equal({}, client.check_key)
  ensure
    ENV.delete('AUTOMATIO_BASE_URL')
  end
end
