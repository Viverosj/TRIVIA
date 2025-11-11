defmodule GameSupervisor do
  @moduledoc """
  Supervisa dinámicamente las partidas activas.
  Cada partida es un GameServer.
  """

  use DynamicSupervisor

  # Iniciar el supervisor y el registro
  def start_link(_opts \\ []) do
    Registry.start_link(keys: :unique, name: :game_registry)
    DynamicSupervisor.start_link(__MODULE__, :ok, name: __MODULE__)
  end

  def init(:ok) do
    DynamicSupervisor.init(strategy: :one_for_one)
  end

  # Crear una nueva partida
  def crear_partida(tema, num_preguntas, tiempo) do
    id = System.unique_integer([:positive])
    opts = [id: id, tema: tema, num_preguntas: num_preguntas, tiempo: tiempo]

    spec = %{
      id: GameServer,
      start: {GameServer, :start_link, [opts]},
      restart: :transient
    }

    case DynamicSupervisor.start_child(__MODULE__, spec) do
      {:ok, _pid} ->
        IO.puts("🎮 Partida creada con ID: #{id}")
        {:ok, id}

      {:error, error} ->
        {:error, error}
    end
  end

  def listar_partidas() do
  Registry.select(:game_registry, [{{:"$1", :_, :_}, [], [:"$1"]}])
  |> Enum.map(fn id ->
    {:ok, info} = GameServer.info(id)
    {id, info}
  end)
end


end
