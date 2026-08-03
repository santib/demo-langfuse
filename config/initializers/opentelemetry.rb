langfuse_host = ENV.fetch("LANGFUSE_HOST", "http://localhost:3000")
langfuse_auth = Base64.strict_encode64(
  "#{ENV["LANGFUSE_PUBLIC_KEY"]}:#{ENV["LANGFUSE_SECRET_KEY"]}"
)

OpenTelemetry::SDK.configure do |c|
  c.service_name = "demo-langfuse"
  c.resource = OpenTelemetry::SDK::Resources::Resource.create("langfuse.environment" => Rails.env.to_s)

  c.add_span_processor(
    OpenTelemetry::SDK::Trace::Export::BatchSpanProcessor.new(
      OpenTelemetry::Exporter::OTLP::Exporter.new(
        endpoint: "#{langfuse_host}/api/public/otel/v1/traces",
        headers: {
          "Authorization" => "Basic #{langfuse_auth}",
          "x-langfuse-ingestion-version" => "4"
        }
      )
    )
  )

  c.use "OpenTelemetry::Instrumentation::RubyLLM", capture_content: true
end
