class MathTutorScorer
  def initialize(item, output, executed_tools: [], unrecorded_calls: [])
    @item = item
    @output = output
    @executed_tools = executed_tools
    @unrecorded_calls = unrecorded_calls
  end

  def scores
    [ correct_score, expected_tools_score ].compact
  end

  private

  attr_reader :item, :output, :executed_tools, :unrecorded_calls

  def correct_score
    expected = item.metadata["expected_answer"]
    return if expected.blank?

    hit = output["response"].to_s.include?(expected)
    { name: "correct", value: hit ? 1 : 0, comment: "expected #{expected}" }
  end

  def expected_tools_score
    expected = item.expected_tools
    return if expected.empty?

    missing = expected - executed_tools
    comment = missing.empty? ? "all called: #{expected.join(', ')}" : "missing: #{missing.join(', ')}"
    comment += " | unrecorded playback: #{unrecorded_calls.uniq.join(', ')}" if unrecorded_calls.any?

    { name: "expected-tools", value: missing.empty? ? 1 : 0, comment: comment }
  end
end
