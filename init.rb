Redmine::Plugin.register :redmine_automatio do
  name 'Automatio'
  author 'Automatio'
  author_url 'https://automatio.ai'
  url 'https://github.com/automatio-co/redmine_automatio'
  description 'Research a question or check a text from an issue. An AI agent opens public web pages and answers with the sources.'
  version '1.0.1'
  requires_redmine version_or_higher: '6.0'

  settings default: { 'api_key' => '' }, partial: 'settings/automatio'

  project_module :automatio do
    permission :use_automatio, { automatio: [:ask, :look] }, require: :member
  end
end

RedmineAutomatio::Hooks
SettingsController.include RedmineAutomatio::KeepKey unless SettingsController.include? RedmineAutomatio::KeepKey
