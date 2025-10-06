Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # MCP server endpoint
  match "/mcp", to: "mcp#handle", via: [ :get, :post ]

  # Tools management API
  resources :tools do
    post :reload, on: :collection
  end

  # Defines the root path route ("/")
  # root "posts#index"
end
