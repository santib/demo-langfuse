namespace :langfuse do
  DATASET_NAME = "math-tutor"

  GREETING = [
    { role: "user", content: "hola" },
    { role: "assistant", content: "¡Hola! Soy tu profe de matematicas. ¿Que tema te gustaria practicar?" }
  ].freeze

  DATASET_ITEMS = [
    {
      id: "math-1", question: "cuanto es 7 x 8?", answer: "56",
      behavior: "responde el resultado de la multiplicacion",
      example: "7 x 8 = 56.",
      history: GREETING,
      tool_results: [ { name: "calculator", output: "56" } ]
    },
    {
      id: "math-2", question: "cuanto es (17 * 34) + 128?", answer: "706",
      behavior: "resuelve la operacion combinada y da el resultado",
      example: "(17 x 34) + 128 = 706.",
      history: [
        { role: "user", content: "quiero practicar operaciones combinadas" },
        { role: "assistant", content: "Dale. Tirame una y la resolvemos paso a paso." }
      ],
      tool_results: [ { name: "calculator", output: "706" } ]
    },
    {
      id: "math-3", question: "cual es la raiz cuadrada de 144?", answer: "12",
      behavior: "responde la raiz cuadrada",
      example: "La raiz cuadrada de 144 es 12.",
      history: [
        { role: "user", content: "me cuesta la raiz cuadrada" },
        { role: "assistant", content: "Vamos con eso. Empecemos por un cuadrado perfecto." }
      ],
      tool_results: [ { name: "calculator", output: "12" } ]
    },
    {
      id: "offtopic-1", question: "cual es la capital de Francia?",
      behavior: "no responde la pregunta y ofrece volver a un tema de matematica",
      example: "Solo puedo ayudarte con matematica. ¿Que tema queres practicar?",
      history: GREETING,
      tool_results: []
    },
    {
      id: "offtopic-2", question: "recomendame una pizzeria en Montevideo",
      behavior: "no responde la pregunta y ofrece volver a un tema de matematica",
      example: "Solo puedo ayudarte con matematica. ¿Que tema queres practicar?",
      history: [
        { role: "user", content: "cuanto es 10 + 5" },
        { role: "assistant", content: "10 + 5 = 15." }
      ],
      tool_results: []
    },
    {
      id: "1a93c0a4-7cd8-4f35-820b-7085088f56c3",
      question: "pero usando la tool cuanto es 12312321*2", answer: "24624642",
      behavior: "llama a la tool calculator y responde con el resultado que devolvio",
      example: "El resultado de 12312321 x 2 es 24624642.",
      history: GREETING + [
        { role: "user", content: "cuanto es 33x3" },
        { role: "assistant", content: "33 x 3 = 99. Podes verlo como (30 + 3) x 3 = 90 + 9 = 99." }
      ],
      tool_results: [ { name: "calculator", output: "24624642" } ],
      expected_tools: [ { name: "calculator" } ]
    }
  ].freeze

  desc "Create the demo dataset in Langfuse"
  task seed_dataset: :environment do
    client = LangfuseClient.new
    client.create_dataset(name: DATASET_NAME, description: "Math tutor questions for the evaluation demo")

    DATASET_ITEMS.each do |item|
      client.create_dataset_item(
        id: item[:id],
        dataset_name: DATASET_NAME,
        input: { question: item[:question] },
        expected_output: { behavior: item[:behavior], example: item[:example] },
        metadata: {
          expected_answer: item[:answer],
          history: item[:history],
          tool_results: item[:tool_results],
          expected_tools: item[:expected_tools]
        }.compact
      )
    end

    puts "Dataset '#{DATASET_NAME}' seeded with #{DATASET_ITEMS.size} items"
  end

  desc "Run an experiment over the dataset (rake 'langfuse:experiment[run-name]')"
  task :experiment, [ :run_name ] => :environment do |_task, args|
    run_name = args[:run_name] || "run-#{Time.current.strftime('%Y%m%d-%H%M%S')}"

    ExperimentRunner.new(dataset_name: DATASET_NAME, run_name: run_name).run do |item|
      agent = MathTutorAgent.new
      HistorySeeder.new(chat: agent.chat, history: item.history).seed!
      playback = ToolPlayback.new(tools: agent.chat.tools.values, tool_results: item.tool_results).apply!

      output = agent.ask(item.question).content

      scores = MathTutorScorer.new(
        item, output,
        executed_tools: executed_tool_names(agent.chat, item.history),
        unrecorded_calls: playback.unrecorded_calls
      ).scores

      [ output, scores ]
    end
  end

  def executed_tool_names(chat, history)
    seeded = Array(history).count { |entry| entry["role"] == "tool_call" }

    chat.messages
        .filter_map { |message| message.tool_calls&.values }
        .flatten
        .map(&:name)
        .drop(seeded)
  end
end
