class ChatResponseSchema < RubyLLM::Schema
  string :response, description: "Free text answer for the user"
end
