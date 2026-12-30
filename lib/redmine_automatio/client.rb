require 'net/http'

module RedmineAutomatio
  # Calls to the Automatio API (https://automatio.ai/api-docs). No call waits for a job to end.
  class Client
    BASE_URL = 'https://automatio.ai/api/v1'.freeze

    class Error < StandardError
      attr_reader :status

      # +status+ is 0 when no answer came.
      def initialize(message, status = 0)
        super(message)
        @status = status
      end

      def passes?
        status == 0 || status == 429 || status >= 500
      end
    end

    def initialize(key = RedmineAutomatio.api_key, base_url: ENV['AUTOMATIO_BASE_URL'].presence || BASE_URL)
      @key = key.to_s.strip
      @base_url = base_url
    end

    def check_key
      request(Net::HTTP::Get, '/me')
    end

    # The same +idempotency_key+ always means the same job, so a repeat never starts a second one.
    def start(goal, idempotency_key)
      request(Net::HTTP::Post, '/agent', goal: goal, idempotencyKey: idempotency_key)
    end

    def job(id)
      request(Net::HTTP::Get, "/agent/#{ERB::Util.url_encode(id)}")
    end

    private

    def request(verb, path, body = nil)
      raise Error.new(I18n.t(:automatio_no_key), 401) if @key.empty?

      response = send_request(verb, URI(@base_url + path), body)
      answer = parse(response.body)
      return answer if response.is_a?(Net::HTTPSuccess) && answer

      raise Error.new(refusal(response.code.to_i, answer), response.code.to_i)
    end

    # Net::HTTP follows no redirects, so the key goes to this address only.
    def send_request(verb, uri, body)
      message = verb.new(uri, 'Authorization' => "Bearer #{@key}", 'Accept' => 'application/json', 'User-Agent' => 'redmine_automatio')
      if body
        message['Content-Type'] = 'application/json'
        message.body = body.to_json
      end
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', open_timeout: 10, read_timeout: 30) do |http|
        http.request(message)
      end
    rescue SystemCallError, SocketError, Timeout::Error, OpenSSL::SSL::SSLError, IOError, Net::ProtocolError
      raise Error.new(I18n.t(:automatio_no_answer))
    end

    def parse(text)
      answer = JSON.parse(text.to_s)
      answer if answer.is_a?(Hash)
    rescue JSON::ParserError
      nil
    end

    def refusal(status, answer)
      return I18n.t(:automatio_bad_key) if status == 401

      words = [answer&.dig('error'), (answer['remedy'].is_a?(Hash) ? answer['remedy']['action'] : nil if answer)]
      words = words.select { |part| part.is_a?(String) && part.present? }
      words.empty? ? I18n.t(:automatio_error_code, code: status) : words.join(' ')
    end
  end
end
