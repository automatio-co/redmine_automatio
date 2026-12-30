class AutomatioController < ApplicationController
  before_action :find_issue, :authorize, only: [:ask, :look]
  before_action :require_admin, only: :check

  rescue_from RedmineAutomatio::Client::Error do |error|
    render json: { error: error.message, again: error.passes? }
  end

  def ask
    text = params[:text].to_s.strip
    return refuse(:automatio_empty) if text.empty?
    return refuse(:automatio_too_long, count: RedmineAutomatio::Text::MAX) if text.length > RedmineAutomatio::Text::MAX
    return render_error(status: 422) unless params[:intent].to_s.match?(/\A[a-f0-9]{32}\z/)

    goal = RedmineAutomatio::Text.goal(params[:kind].to_s, text, (@issue if params[:with_issue] == '1'))
    key = Digest::SHA256.hexdigest([User.current.id, @issue.id, params[:intent], goal].join('|'))
    job = RedmineAutomatio::Client.new.start(goal, key)
    render json: { ref: verifier.generate([User.current.id, @issue.id, job['jobId']]) }
  end

  def look
    user_id, issue_id, job_id = verifier.verified(params[:ref].to_s)
    return deny_access unless user_id == User.current.id && issue_id == @issue.id

    job = RedmineAutomatio::Client.new.job(job_id)
    return render(json: { running: true }) if job['status'] == 'running'

    answer = job['result'].to_s
    render json: {
      html: answer.present? ? RedmineAutomatio::Text.html(answer) : '',
      comment: RedmineAutomatio::Text.for_comment(answer),
      message: ending(job)
    }
  end

  def check
    begin
      RedmineAutomatio::Client.new.check_key
      flash[:notice] = l(:automatio_key_works)
    rescue RedmineAutomatio::Client::Error => e
      flash[:error] = e.message
    end
    redirect_to plugin_settings_path('redmine_automatio')
  end

  private

  # A person can read only the jobs that they started on this issue.
  def verifier
    Rails.application.message_verifier('redmine_automatio')
  end

  def refuse(message, **values)
    render json: { error: l(message, **values), again: true }
  end

  def ending(job)
    return l(:automatio_private) if job['resultWithheld']

    case job['status']
    when 'completed' then job['result'].present? ? '' : l(:automatio_no_text)
    when 'awaiting_input' then l(:automatio_asks)
    when 'cancelled' then l(:automatio_stopped)
    else l(:automatio_failed)
    end
  end
end
