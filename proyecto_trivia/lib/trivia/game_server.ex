defmodule GameServer do
  @moduledoc """
  Módulo que maneja una partida multijugador concurrente de Trivia.
  Cada partida corre como un proceso GenServer independiente.
  """

  use GenServer
  alias QuestionBank
  alias UserManager

  # --------------------------------------------------
  # ESTRUCTURA DE LA PARTIDA
  # --------------------------------------------------
  defstruct [
    :id,
    :tema,
    :num_preguntas,
    :tiempo,                # segundos por pregunta
    jugadores: [],          # lista de nombres
    puntajes: %{},          # mapa jugador => puntaje
    preguntas: [],          # lista de preguntas
    actual: 0,              # índice de la pregunta actual
    respuestas_actual: %{}, # mapa jugador => respuesta actual
    estado: :esperando      # :esperando | :en_juego | :finalizado
  ]

  # --------------------------------------------------
  # API PÚBLICA
  # --------------------------------------------------

  # Inicia un GenServer de partida
  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: via_tuple(opts[:id]))
  end

  # Genera un nombre único para el registro del proceso
  defp via_tuple(id), do: {:via, Registry, {:game_registry, id}}

  # API de control de la partida
  def unirse_a_partida(id, jugador), do: GenServer.call(via_tuple(id), {:agregar_jugador, jugador})
  def iniciar(id), do: GenServer.call(via_tuple(id), :iniciar)
  def responder(id, jugador, respuesta), do: GenServer.call(via_tuple(id), {:responder, jugador, respuesta})
  def info(id), do: GenServer.call(via_tuple(id), :info)

  # --------------------------------------------------
  # CALLBACKS DE GENSERVER
  # --------------------------------------------------

  def init(opts) do
    estado = %__MODULE__{
      id: opts[:id],
      tema: opts[:tema],
      num_preguntas: opts[:num_preguntas],
      tiempo: opts[:tiempo],
      preguntas: QuestionBank.obtener_aleatorias(opts[:tema], opts[:num_preguntas])
    }

    IO.puts("✅ Partida #{estado.id} creada (tema: #{estado.tema})")
    {:ok, estado}
  end

  def handle_call(:info, _from, estado), do: {:reply, estado, estado}

  # --------------------------------------------------
  # UNIRSE A PARTIDA
  # --------------------------------------------------
  def handle_call({:agregar_jugador, jugador}, _from, estado) do
    cond do
      estado.estado != :esperando ->
        {:reply, {:error, "La partida ya comenzó"}, estado}

      Enum.member?(estado.jugadores, jugador) ->
        {:reply, {:error, "El jugador ya está en la partida"}, estado}

      length(estado.jugadores) >= 4 ->
        {:reply, {:error, "La partida está llena (máx. 4 jugadores)"}, estado}

      true ->
        nuevo_estado = %{
          estado
          | jugadores: estado.jugadores ++ [jugador],
            puntajes: Map.put(estado.puntajes, jugador, 0)
        }

        IO.puts("👤 #{jugador} se unió a la partida #{estado.id}")
        {:reply, {:ok, "Jugador agregado"}, nuevo_estado}
    end
  end

  # --------------------------------------------------
  # INICIAR PARTIDA
  # --------------------------------------------------
  def handle_call(:iniciar, _from, estado) do
    cond do
      estado.estado == :en_juego ->
        {:reply, {:error, "La partida ya está en curso"}, estado}

      estado.jugadores == [] ->
        {:reply, {:error, "No hay jugadores en la partida"}, estado}

      true ->
        IO.puts("\n🚀 La partida #{estado.id} ha comenzado!\n")
        Process.send_after(self(), :siguiente_pregunta, 0)
        nuevo_estado = %{estado | estado: :en_juego, actual: 0, respuestas_actual: %{}}
        {:reply, {:ok, "Partida iniciada"}, nuevo_estado}
    end
  end

  # --------------------------------------------------
  # REGISTRAR RESPUESTA DE UN JUGADOR
  # --------------------------------------------------
  def handle_call({:responder, jugador, resp}, _from, estado) do
    cond do
      estado.estado != :en_juego ->
        {:reply, {:error, "La partida no está en curso"}, estado}

      Map.has_key?(estado.respuestas_actual, jugador) ->
        {:reply, {:error, "Ya respondiste esta pregunta"}, estado}

      true ->
        nuevo_respuestas = Map.put(estado.respuestas_actual, jugador, resp)
        {:reply, {:ok, "Respuesta recibida"}, %{estado | respuestas_actual: nuevo_respuestas}}
    end
  end

  # --------------------------------------------------
  # MANEJO DE PREGUNTAS
  # --------------------------------------------------
  def handle_info(:siguiente_pregunta, estado) do
    pregunta = Enum.at(estado.preguntas, estado.actual)

    if pregunta == nil do
      # FIN DE LA PARTIDA
      IO.puts("\n🏁 Partida #{estado.id} finalizada. Ranking final:")

      ranking =
        estado.puntajes
        |> Enum.sort_by(fn {_jug, puntos} -> -puntos end)

      Enum.each(ranking, fn {jug, puntos} ->
        IO.puts("  #{jug}: #{puntos} puntos")
        UserManager.actualizar_puntaje(jug, puntos)
      end)

      guardar_resultado(estado, ranking)
      {:noreply, %{estado | estado: :finalizado}}
    else
      # MOSTRAR LA PREGUNTA
      IO.puts("\n❓ Pregunta #{estado.actual + 1}: #{pregunta.texto}")
      Enum.each(Enum.with_index(pregunta.opciones), fn {op, i} ->
  letra = Enum.at(["a", "b", "c", "d"], i)
  IO.puts("  #{letra}) #{op}")
end)

      IO.puts("⏱️ Tiempo: #{estado.tiempo} segundos. Usa: GameServer.responder(#{estado.id}, \"nombre\", \"opcion\")")

      Process.send_after(self(), :fin_pregunta, estado.tiempo * 1000)
      {:noreply, %{estado | actual: estado.actual + 1, respuestas_actual: %{}}}
    end
  end

  def handle_info(:fin_pregunta, estado) do
  pregunta = Enum.at(estado.preguntas, estado.actual - 1)

  nuevo_estado =
    Enum.reduce(estado.jugadores, estado, fn jug, acc ->
      resp = Map.get(acc.respuestas_actual, jug)

      # Convertir letra a número
      indice_respuesta =
        case resp do
          "a" -> 1
          "b" -> 2
          "c" -> 3
          "d" -> 4
          _ -> 0
        end

      puntos =
        cond do
          resp == nil ->
            IO.puts("#{jug} no respondió. -5 puntos")
            -5

          indice_respuesta == pregunta.correcta ->
            IO.puts("#{jug} respondió correctamente. +10 puntos")
            10

          true ->
            IO.puts("#{jug} respondió incorrectamente. -5 puntos")
            -5
        end

      %{acc | puntajes: Map.update!(acc.puntajes, jug, &(&1 + puntos))}
    end)

  # Pasar a la siguiente pregunta
  Process.send_after(self(), :siguiente_pregunta, 0)
  {:noreply, nuevo_estado}
end


  # --------------------------------------------------
  # FUNCIONES AUXILIARES
  # --------------------------------------------------
  defp guardar_resultado(estado, ranking) do
    File.mkdir_p!("data")
    timestamp = NaiveDateTime.local_now() |> NaiveDateTime.to_string()

    linea =
      "[#{timestamp}] Partida #{estado.id} | Tema: #{estado.tema} | Ranking: #{inspect(ranking)}\n"

    File.write!("data/resultados.log", linea, [:append])
  end
end
