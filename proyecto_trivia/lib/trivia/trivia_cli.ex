defmodule TriviaCLI do
  @moduledoc """
  Interfaz de línea de comandos (CLI) para el juego de Trivia.
  Permite registrarse, iniciar sesión, crear y jugar partidas multijugador,
  ver rankings y salir.
  """

  alias UserManager
  alias GameServer
  alias DynamicSupervisor

  # ---------------------------------------------------------
  # INICIO DE SESIÓN
  # ---------------------------------------------------------
  def init_session do
    IO.puts("\n🎮 Bienvenido a *TRIVIA ELIXIR* 🎮\n")
    menu_principal()
  end

  # ---------------------------------------------------------
  # MENÚ PRINCIPAL
  # ---------------------------------------------------------
  def menu_principal do
    IO.puts("""
    \n📜 MENÚ PRINCIPAL
    1. Registrarse
    2. Iniciar sesión
    3. Ver ranking general
    4. Ver ranking por tema
    5. Salir
    """)

    opcion = IO.gets("Selecciona una opción: ") |> String.trim()

    case opcion do
      "1" -> registrar_usuario()
      "2" -> iniciar_sesion()
      "3" -> mostrar_ranking_general()
      "4" -> mostrar_ranking_por_tema()
      "5" -> IO.puts("👋 ¡Gracias por jugar! Hasta pronto.\n")
      _ ->
        IO.puts("❌ Opción no válida.\n")
        menu_principal()
    end
  end

  # ---------------------------------------------------------
  # REGISTRO E INICIO DE SESIÓN
  # ---------------------------------------------------------
  defp registrar_usuario do
    nombre = IO.gets("Nombre de usuario: ") |> String.trim()
    contrasena = IO.gets("Contraseña: ") |> String.trim()

    case UserManager.registrar_usuario(nombre, contrasena) do
      {:ok, msg} -> IO.puts("✅ #{msg}\n")
      {:error, msg} -> IO.puts("⚠️ #{msg}\n")
    end

    menu_principal()
  end

  defp iniciar_sesion do
    nombre = IO.gets("Usuario: ") |> String.trim()
    contrasena = IO.gets("Contraseña: ") |> String.trim()

    case UserManager.iniciar_sesion(nombre, contrasena) do
      {:ok, msg} ->
        IO.puts("✅ #{msg}\n")
        menu_juego(nombre)

      {:error, msg} ->
        IO.puts("⚠️ #{msg}\n")
        menu_principal()
    end
  end

  # ---------------------------------------------------------
  # MENÚ DEL JUGADOR
  # ---------------------------------------------------------
  defp menu_juego(nombre) do
    IO.puts("""
    \n🎯 MENÚ DEL JUGADOR (#{nombre})
    1. Crear nueva partida
    2. Unirse a una partida existente
    3. Iniciar partida (si eres el creador)
    4. Ver puntaje
    5. Ver ranking general
    6. Ver ranking por tema
    7. Cerrar sesión
    """)

    opcion = IO.gets("Selecciona una opción: ") |> String.trim()

    case opcion do
      "1" -> crear_partida(nombre)
      "2" -> unirse_partida(nombre)
      "3" -> iniciar_partida(nombre)
      "4" -> ver_puntaje(nombre)
      "5" -> mostrar_ranking_general()
      "6" -> mostrar_ranking_por_tema()
      "7" ->
        IO.puts("👋 Sesión cerrada.\n")
        menu_principal()

      _ ->
        IO.puts("❌ Opción no válida.")
        menu_juego(nombre)
    end
  end

  # ---------------------------------------------------------
  # OPCIONES DE PARTIDA
  # ---------------------------------------------------------

  # Crear una nueva partida
  defp crear_partida(nombre) do
    id = IO.gets("🔢 ID de la partida: ") |> String.trim()
    tema = IO.gets("📚 Tema: ") |> String.trim()
    num = IO.gets("❓ Número de preguntas: ") |> String.trim() |> String.to_integer()
    tiempo = IO.gets("⏱️ Tiempo por pregunta (segundos): ") |> String.trim() |> String.to_integer()

    case DynamicSupervisor.start_child(GameSupervisor, {GameServer, [id: id, tema: tema, num_preguntas: num, tiempo: tiempo]}) do
      {:ok, _pid} ->
        GameServer.unirse_a_partida(id, nombre)
        IO.puts("✅ Partida '#{id}' creada y #{nombre} se unió como jugador.\n")

      {:error, {:already_started, _pid}} ->
        IO.puts("⚠️ Ya existe una partida con ese ID.\n")

      error ->
        IO.puts("❌ Error al crear partida: #{inspect(error)}")
    end

    menu_juego(nombre)
  end

  # Unirse a partida existente
  defp unirse_partida(nombre) do
    id = IO.gets("🔢 ID de la partida a unirse: ") |> String.trim()

    case GameServer.unirse_a_partida(id, nombre) do
      {:ok, msg} -> IO.puts("✅ #{msg}\n")
      {:error, msg} -> IO.puts("⚠️ #{msg}\n")
    end

    menu_juego(nombre)
  end

  # Iniciar partida
  defp iniciar_partida(nombre) do
  id = IO.gets("🔢 ID de la partida a iniciar: ") |> String.trim()

  case GameServer.iniciar(id) do
    {:ok, msg} ->
      IO.puts("🚀 #{msg}\n")
      IO.puts("🎯 Usa el formato 'answer 1 b' para responder o 'exit' para salir.\n")

      # Inicia modo de respuestas para el jugador actual
      escuchar_respuestas(id, nombre)

    {:error, msg} ->
      IO.puts("⚠️ #{msg}\n")
  end

  menu_principal()
end


  # ---------------------------------------------------------
  # RANKING Y PUNTAJE
  # ---------------------------------------------------------
  defp ver_puntaje(nombre) do
    case UserManager.ver_puntaje(nombre) do
      {:ok, p} -> IO.puts("⭐ Puntaje total de #{nombre}: #{p}\n")
      {:error, msg} -> IO.puts("⚠️ #{msg}\n")
    end

    menu_juego(nombre)
  end

  defp mostrar_ranking_general do
    IO.puts("\n🏆 RANKING GENERAL:")
    ranking = UserManager.ver_ranking()

    if ranking == [] do
      IO.puts("No hay usuarios registrados todavía.\n")
    else
      Enum.each(ranking, fn {nombre, puntos} ->
        IO.puts("- #{nombre}: #{puntos} puntos")
      end)
    end

    IO.puts("")
    menu_principal()
  end

  defp mostrar_ranking_por_tema do
    tema = IO.gets("Ingrese el nombre del tema: ") |> String.trim()
    IO.puts("\n🏅 RANKING POR TEMA: #{String.capitalize(tema)}")

    ranking = UserManager.ver_ranking_por_tema(tema)

    if ranking == [] do
      IO.puts("No hay puntajes registrados para este tema.\n")
    else
      Enum.each(ranking, fn {nombre, puntos} ->
        IO.puts("- #{nombre}: #{puntos} puntos")
      end)
    end

    IO.puts("")
    menu_principal()
  end

    # ---------------------------------------------------------
  # MODO DE RESPUESTAS DIRECTAS (answer N OPCION)
  # ---------------------------------------------------------
  def escuchar_respuestas(id_partida, jugador) do
    # Permite que el jugador escriba directamente "answer 1 b"
    input = IO.gets("> ") |> String.trim()

    cond do
      input == "" ->
        escuchar_respuestas(id_partida, jugador)

      String.starts_with?(String.downcase(input), "answer") ->
        # Divide el comando en ["answer", "1", "b"]
        partes = String.split(input, " ")

        case partes do
          ["answer", _num, opcion] ->
            # Convertimos la letra (a,b,c,d) en número (1,2,3,4)
            opcion_num =
              opcion
              |> String.upcase()
              |> case do
                "A" -> "1"
                "B" -> "2"
                "C" -> "3"
                "D" -> "4"
                otro -> otro
              end

            GameServer.responder(id_partida, jugador, opcion_num)
            escuchar_respuestas(id_partida, jugador)

          _ ->
            IO.puts("⚠️ Formato inválido. Usa: answer 1 b")
            escuchar_respuestas(id_partida, jugador)
        end

      String.downcase(input) in ["exit", "salir"] ->
        IO.puts("👋 Saliendo del modo de respuestas...")
        :ok

      true ->
        IO.puts("❌ Comando no reconocido. Usa 'answer 1 b' o 'exit'")
        escuchar_respuestas(id_partida, jugador)
    end
  end
  def start(), do: init_session()


end
