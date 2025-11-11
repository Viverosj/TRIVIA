defmodule Game do
  @moduledoc """
  Módulo que maneja la dinámica del juego de trivia.
  """

  alias QuestionBank

  defstruct [
    :jugador,
    :puntaje,
    :preguntas,
    :actual,
    :tema
  ]

  # ----------------------------------------------------------
  # Iniciar el juego
  # ----------------------------------------------------------
  def jugar(nombre, tema \\ "ciencia") do
    IO.puts("🎮 Comienza el juego para #{nombre} (tema: #{tema})!\n")

    preguntas = QuestionBank.obtener_aleatorias(tema, 3)

    if preguntas == [] do
      IO.puts("⚠️ No hay preguntas disponibles para el tema '#{tema}'.")
    else
      estado = %Game{
        jugador: nombre,
        puntaje: 0,
        preguntas: preguntas,
        actual: 1,
        tema: tema
      }

      hacer_pregunta(estado)
    end
  end

  # ----------------------------------------------------------
  # Mostrar las preguntas y procesar respuestas
  # ----------------------------------------------------------
  defp hacer_pregunta(%Game{preguntas: preguntas, actual: num, puntaje: puntos, jugador: nombre, tema: tema} = estado) do
    if num > length(preguntas) do
      IO.puts("\n✅ Juego terminado. Puntaje final: #{puntos}")

      # Guardar el resultado en el archivo log
      guardar_resultado(nombre, tema, puntos, length(preguntas))
    else
      pregunta = Enum.at(preguntas, num - 1)

      IO.puts("\n❓ #{pregunta.texto}")
      Enum.each(Enum.with_index(pregunta.opciones, 1), fn {opcion, i} ->
        IO.puts("  #{i}. #{opcion}")
      end)

      respuesta = IO.gets("👉 Tu respuesta: ") |> String.trim()

      nuevo_estado =
        if String.to_integer(respuesta) == pregunta.correcta do
          IO.puts("🎉 ¡Correcto! +10 puntos.")
          %{estado | puntaje: puntos + 10, actual: num + 1}
        else
          IO.puts("❌ Incorrecto. -5 puntos.")
          %{estado | puntaje: puntos - 5, actual: num + 1}
        end

      hacer_pregunta(nuevo_estado)
    end
  end

  # ----------------------------------------------------------
  # Guardar resultados en el archivo resultados.log
  # ----------------------------------------------------------
  defp guardar_resultado(nombre, tema, puntaje, total) do
    # Asegurarnos de que la carpeta data exista
    File.mkdir_p!("data")

    # Crear el mensaje que se guardará
    timestamp = NaiveDateTime.local_now() |> NaiveDateTime.to_string()
    linea = "[#{timestamp}] Usuario: #{nombre} | Tema: #{tema} | Puntaje: #{puntaje}/#{total}\n"

    # Guardar en modo "append" (agregar al final sin borrar lo anterior)
    File.write!("data/resultados.log", linea, [:append])
  end
end
