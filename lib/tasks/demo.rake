namespace :demo do
  DELETE_BATCH = 100

  desc "Delete every Langfuse trace and every local chat so the demo starts from scratch"
  task reset: :environment do
    client = LangfuseClient.new
    trace_ids = client.trace_ids

    puts "Deleting #{trace_ids.size} trace(s) from #{ENV.fetch('LANGFUSE_HOST', 'http://localhost:3000')}"
    trace_ids.each_slice(DELETE_BATCH) { |chunk| client.delete_traces(chunk) }

    chats = Chat.count
    Chat.destroy_all
    puts "Deleted #{chats} local chat(s)"

    puts "Done. Langfuse deletes traces asynchronously, so give the worker a few seconds."
  end
end
