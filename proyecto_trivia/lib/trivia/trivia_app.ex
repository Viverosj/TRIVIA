defmodule TriviaApp do
  @moduledoc """
  Aplicación principal del servidor de Trivia.
  Inicia los supervisores y servicios base del sistema.
  """

  use Application

  def start(_type, _args) do
    children = [ 
      # Registro global de partidas
      {Registry, keys: :unique, name: :game_registry},

      # Supervisor dinámico para las partidas
      {DynamicSupervisor, strategy: :one_for_one, name: GameSupervisor},

      # Agente que maneja los usuarios
      UserManager
    ]

    IO.puts("""
    🚀 Iniciando servidor de Trivia...
    ---------------------------------
    Usa:
      iex> TriviaCLI.menu_principal()
    para comenzar el menú interactivo.
    """)

    Supervisor.start_link(children, strategy: :one_for_one, name: Trivia.Supervisor)
  end
end
