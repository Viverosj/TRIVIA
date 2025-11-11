defmodule QuestionBank do
  @moduledoc """
  Módulo encargado de manejar las preguntas del juego.
  Carga preguntas desde el archivo `data/questions.dat` y las organiza por tema.
  """

  @ruta "data/questions.dat"

  # Estructura de una pregunta
  defstruct [
    :tema,
    :texto,
    :opciones,
    :correcta
  ]

  # 📚 Cargar todas las preguntas desde el archivo
  def cargar_preguntas do
    case File.read(@ruta) do
      {:ok, contenido} ->
        contenido
        |> String.split("\n", trim: true)
        |> Enum.map(&String.split(&1, ","))
        |> Enum.map(fn
          [tema, texto, o1, o2, o3, o4, correcta] ->
            %QuestionBank{
              tema: tema,
              texto: texto,
              opciones: [o1, o2, o3, o4],
              correcta: String.to_integer(String.trim(correcta))

            }

          _ -> nil
        end)
        |> Enum.reject(&is_nil/1)

      {:error, _} ->
        IO.puts("❌ No se pudo leer el archivo de preguntas.")
        []
    end
  end

  # 🎯 Obtener preguntas filtradas por tema
  def obtener_por_tema(tema) do
    cargar_preguntas()
    |> Enum.filter(fn pregunta -> pregunta.tema == tema end)
  end

  # 🔀 Obtener una lista aleatoria de N preguntas por tema
  def obtener_aleatorias(tema, cantidad \\ 3) do
    obtener_por_tema(tema)
    |> Enum.shuffle()
    |> Enum.take(cantidad)
  end
end 
