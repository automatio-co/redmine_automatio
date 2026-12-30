module RedmineAutomatio
  class << self
    # AUTOMATIO_API_KEY in the environment of the server wins over the saved key.
    def api_key
      ENV['AUTOMATIO_API_KEY'].presence || Redmine::Ciphering.decrypt_text(saved_key)
    end

    # As it is in the database: encrypted when database_cipher_key is set in config/configuration.yml.
    def saved_key
      Setting.plugin_redmine_automatio['api_key'].to_s
    end
  end
end
