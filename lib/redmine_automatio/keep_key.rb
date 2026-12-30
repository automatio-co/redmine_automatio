module RedmineAutomatio
  # The settings page never shows the saved key, so an empty field means "keep it".
  module KeepKey
    def self.included(base)
      base.before_action :keep_automatio_key, only: :plugin
    end

    private

    def keep_automatio_key
      return unless request.post? && params[:id] == 'redmine_automatio'

      typed = params.dig(:settings, :api_key).to_s.strip
      forget = params.dig(:settings, :forget) == '1'
      key = typed.empty? ? RedmineAutomatio.saved_key : Redmine::Ciphering.encrypt_text(typed)
      params[:settings] = { api_key: forget ? '' : key }
    end
  end
end
