class Calculator < RubyLLM::Tool
  description "Evaluates simple arithmetic expressions in Ruby"
  param :expression, desc: "Arithmetic expression, e.g. (2 + 3) * 4.5"

  def execute(expression:)
    return { error: "Only arithmetic expressions are allowed" } unless expression.match?(%r{\A[\d\s+\-*/().%]+\z})

    eval(expression).to_s
  rescue StandardError, SyntaxError => e
    { error: e.message }
  end
end
