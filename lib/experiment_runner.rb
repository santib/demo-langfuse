class ExperimentRunner
  def initialize(dataset_name:, run_name:)
    @dataset_name = dataset_name
    @run_name = run_name
    @client = LangfuseClient.new
    @experiment_id = Digest::UUID.uuid_v5(Digest::UUID::OID_NAMESPACE, "#{dataset_name}/#{run_name}")
  end

  def run(&task)
    items = client.dataset_items(dataset_name).map { |data| DatasetItem.new(data) }
    puts "Running #{items.size} item(s) of #{dataset_name.inspect} as #{run_name.inspect}"
    items.each { |item| run_item(item, task) }
  ensure
    OpenTelemetry.tracer_provider.force_flush
    puts "Done. See Experiments > #{run_name} in Langfuse."
  end

  private

  attr_reader :dataset_name, :run_name, :client, :experiment_id

  def run_item(item, task)
    tracer.in_span("experiment-item-run") do |span|
      link_experiment_item(item, span)
      output, scores = task.call(item)
      record(span, item, output, scores)
    end
  rescue StandardError => e
    warn "  [#{item.id}] ERROR #{e.class}: #{e.message}"
    warn "    #{e.backtrace.first}"
  end

  def link_experiment_item(item, span)
    span.add_attributes(
      "langfuse.experiment.id" => experiment_id,
      "langfuse.experiment.name" => run_name,
      "langfuse.experiment.dataset.id" => item.dataset_id,
      "langfuse.experiment.item.id" => item.id,
      "langfuse.experiment.item.root_observation_id" => span.context.hex_span_id,
      "langfuse.experiment.item.expected_output" => item.expected_output.to_json
    )
  end

  def record(span, item, output, scores)
    span.add_attributes(
      "langfuse.observation.input" => item.input.to_json,
      "langfuse.observation.output" => output.to_json
    )

    scores.each do |score|
      client.create_score(
        name: score[:name],
        value: score[:value],
        comment: score[:comment],
        trace_id: span.context.hex_trace_id,
        observation_id: span.context.hex_span_id
      )
    end

    puts "  [#{item.id}] #{scores.map { |score| "#{score[:name]}=#{score[:value]}" }.join(' ')}"
  end

  def tracer
    @tracer ||= OpenTelemetry.tracer_provider.tracer("experiments")
  end
end
