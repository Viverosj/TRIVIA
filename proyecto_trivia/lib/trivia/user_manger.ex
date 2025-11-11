defmodule UserManager do
  @moduledoc """
  Módulo para manejar usuarios del juego de trivia.

  Permite:
  - Registrar e iniciar sesión.
  - Consultar y actualizar puntaje (global y por tema).
  - Ver ranking histórico general o por categoría.

  Los datos se guardan en un archivo binario: "data/users.dat".
  """

  use Agent
  @ruta_archivo "data/users.dat"

  # ----------------------------------------------------------
  # Inicialización
  # ----------------------------------------------------------
  def start_link(_opciones \\ []) do
    Agent.start_link(fn -> cargar_usuarios() end, name: __MODULE__)
  end

  # ----------------------------------------------------------
  # Cargar y guardar datos
  # ----------------------------------------------------------
  defp cargar_usuarios do
    case File.read(@ruta_archivo) do
      {:ok, datos_binarios} -> :erlang.binary_to_term(datos_binarios)
      {:error, _} -> %{}
    end
  end

  defp guardar_usuarios(usuarios) do
    datos_binarios = :erlang.term_to_binary(usuarios)
    File.write!(@ruta_archivo, datos_binarios)
  end

  # ----------------------------------------------------------
  # Registro
  # ----------------------------------------------------------
  def registrar_usuario(nombre, contrasena) do
    Agent.get_and_update(__MODULE__, fn usuarios ->
      if Map.has_key?(usuarios, nombre) do
        {{:error, "El usuario ya existe"}, usuarios}
      else
        nuevo_usuario = %{
          nombre: nombre,
          contrasena: contrasena,
          puntaje: 0,
          temas: %{}   # nuevo: guarda puntaje por tema
        }

        nuevos_usuarios = Map.put(usuarios, nombre, nuevo_usuario)
        guardar_usuarios(nuevos_usuarios)
        {{:ok, "Usuario registrado correctamente"}, nuevos_usuarios}
      end
    end)
  end

  # ----------------------------------------------------------
  # Login
  # ----------------------------------------------------------
  def iniciar_sesion(nombre, contrasena) do
    Agent.get(__MODULE__, fn usuarios ->
      case Map.get(usuarios, nombre) do
        nil -> {:error, "El usuario no existe"}
        %{contrasena: ^contrasena} -> {:ok, "Inicio de sesión exitoso"}
        _ -> {:error, "Contraseña incorrecta"}
      end
    end)
  end

  # ----------------------------------------------------------
  # Puntajes
  # ----------------------------------------------------------
  def ver_puntaje(nombre) do
    Agent.get(__MODULE__, fn usuarios ->
      case Map.get(usuarios, nombre) do
        nil -> {:error, "Usuario no encontrado"}
        %{puntaje: p} -> {:ok, p}
      end
    end)
  end

  # ✅ Actualizar puntaje global y por tema
  def actualizar_puntaje(nombre, cambio, tema \\ nil) do
    Agent.get_and_update(__MODULE__, fn usuarios ->
      case Map.get(usuarios, nombre) do
        nil ->
          {{:error, "Usuario no encontrado"}, usuarios}

        usuario ->
          # Actualizar puntaje global
          nuevo_puntaje = usuario.puntaje + cambio

          # Actualizar puntaje por tema si se especifica
          nuevos_temas =
            if tema do
              Map.update(usuario.temas, tema, cambio, &(&1 + cambio))
            else
              usuario.temas
            end

          usuario_actualizado = %{usuario | puntaje: nuevo_puntaje, temas: nuevos_temas}
          nuevos_usuarios = Map.put(usuarios, nombre, usuario_actualizado)
          guardar_usuarios(nuevos_usuarios)

          {{:ok, "Nuevo puntaje total: #{nuevo_puntaje}"}, nuevos_usuarios}
      end
    end)
  end

  # ----------------------------------------------------------
  # Ranking general
  # ----------------------------------------------------------
  def ver_ranking do
    Agent.get(__MODULE__, fn usuarios ->
      usuarios
      |> Enum.map(fn {nombre, datos} -> {nombre, datos.puntaje} end)
      |> Enum.sort_by(fn {_nombre, puntaje} -> -puntaje end)
    end)
  end

  # ----------------------------------------------------------
  # Ranking por tema
  # ----------------------------------------------------------
  def ver_ranking_por_tema(tema) do 
    Agent.get(__MODULE__, fn usuarios ->
      usuarios
      |> Enum.map(fn {nombre, datos} ->
        puntos = Map.get(datos.temas, tema, 0)
        {nombre, puntos}
      end)
      |> Enum.reject(fn {_n, p} -> p == 0 end)
      |> Enum.sort_by(fn {_nombre, puntaje} -> -puntaje end)
    end)
  end

  def reset do
  Agent.update(__MODULE__, fn _ -> %{} end)
  IO.puts("✅ Todos los usuarios han sido eliminados del sistema.")
  :ok
end

end
