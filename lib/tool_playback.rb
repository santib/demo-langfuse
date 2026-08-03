class ToolPlayback
  FALLBACK = "No recorded result available for this tool in playback mode.".freeze

  attr_reader :unrecorded_calls

  def initialize(tools:, tool_results:)
    @tools = tools
    @tool_results = tool_results
    @unrecorded_calls = []
  end

  def apply!
    tools.each { |tool| override!(tool) }
    self
  end

  private

  attr_reader :tools, :tool_results

  def outputs
    @outputs ||= Array(tool_results).group_by { |result| result["name"] }
                                    .transform_values { |results| results.map { |result| result["output"] } }
  end

  def override!(tool)
    queue = (outputs[tool.name] || []).dup
    unrecorded = unrecorded_calls

    tool.define_singleton_method(:execute) do |**_args|
      unrecorded << name if queue.empty?
      (queue.length > 1 ? queue.shift : queue.first) || FALLBACK
    end
  end
end
