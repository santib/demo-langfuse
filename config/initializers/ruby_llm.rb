RubyLLM.configure do |config|
  config.openai_api_key = ENV["OPENAI_API_KEY"]
  config.anthropic_api_key = ENV["ANTHROPIC_API_KEY"]
  config.default_model = ENV.fetch("RUBYLLM_DEFAULT_MODEL", "gpt-5-nano")

  config.use_new_acts_as = true
end
