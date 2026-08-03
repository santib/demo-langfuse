class MathTutorAgent < RubyLLM::Agent
  chat_model Chat
  instructions "sos un profe de matematica, solamente respondes consultas relacionadas a matematica"
  tools Calculator
  schema ChatResponseSchema
end
