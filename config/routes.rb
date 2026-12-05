# frozen_string_literal: true

Rails.application.routes.draw do
  # mount Sidekiq::Web => '/sidekiq'
  # Queue administration is not a company-scoped feature.
  mount GoodJob::Engine => 'good_job' if Rails.env.development? && ENV['ENABLE_LOCAL_GOOD_JOB_DASHBOARD'] == '1'

  # Snap.Erp - Financeiro e contabilidade (inspirado na organizacao SIGAFIN/SIGACTB do Protheus)
  namespace :finance, path: 'financeiro' do
    resources :chart_accounts, path: 'plano-de-contas', except: %i[show] do
      post :install_template, on: :collection
    end
    resources :cost_centers, path: 'centros-de-custo', except: %i[show]
    resources :bank_accounts, path: 'bancos', except: %i[show destroy]
    resources :journal_entries, path: 'lancamentos', except: %i[destroy] do
      post :reverse, on: :member
    end
    resources :accounting_periods, path: 'calendario-contabil', only: %i[index] do
      collection do
        post :close
        post :reopen
      end
    end
    resources :posting_rules, path: 'lancamento-padrao', only: %i[index] do
      patch :update_all, on: :collection
    end
    resources :reconciliations, path: 'conciliacao', only: %i[index] do
      collection do
        post :import
        post :confirm_strong
        post :create_rule
      end
      member do
        post :match
        post :post_entry
        post :ignore
        post :undo
        delete :destroy_rule
      end
    end
    get 'razao', to: 'reports#ledger', as: :ledger
    get 'balancete', to: 'reports#trial_balance', as: :trial_balance
  end

  resources :productions do
    collection do
      get 'missing_pieces'
      get 'products_in_production_report'
      get 'unpaid_confirmed'  # Add this line
      get 'price_per_piece_report'
      get 'calendar'
    end
    member do
      patch :verify
      get :service_order_pdf
      get :payment_order_pdf  # Add this line
    end
  end

  resources :tailors
  get 'dashboards/others_status'

  resources :bling_order_items

  resources :bling_order_item_histories, only: :index do
    collection do
      get :day_quantities
    end
  end

  resources :bling_order_item_owners, only: :index do
    collection do
      get :day_quantities
      get :verification
    end
  end

  resources :shein_bling_order_items, only: :index

  resources :shein_dashboards
  resources :shein_orders do
    collection do
      get :upload
      post :import
    end
  end

  resources :finance_data do
    collection do
      get :upload
      post :import
    end
  end

  devise_for :users

  get 'meu-trabalho', to: 'team/home#index', as: :team_home
  resources :team_memberships, path: 'acessos', only: %i[index new create] do
    post :review, on: :collection
    member do
      post :resend
      patch :revoke
    end
  end

  get 'education', to: 'education/pilot#index', as: :education
  post 'education/cohorts', to: 'education/pilot#create_cohort', as: :education_cohorts
  post 'education/enrollments', to: 'education/pilot#create_enrollment', as: :education_enrollments
  patch 'education/enrollments/:id/confirm', to: 'education/pilot#confirm', as: :confirm_education_enrollment

  get 'clinic', to: 'clinic/pilot#index', as: :clinic
  post 'clinic/professionals', to: 'clinic/pilot#create_professional', as: :clinic_professionals
  post 'clinic/procedures', to: 'clinic/pilot#create_procedure', as: :clinic_procedures
  post 'clinic/appointments', to: 'clinic/pilot#create_appointment', as: :clinic_appointments
  patch 'clinic/appointments/:id/complete', to: 'clinic/pilot#complete', as: :complete_clinic_appointment
  patch 'clinic/appointments/:id/cancel', to: 'clinic/pilot#cancel', as: :cancel_clinic_appointment

  namespace :purchasing, path: 'compras' do
    resources :quotations, path: 'cotacoes', only: %i[index new create show] do
      post :check_reorder, on: :collection
      member do
        post :add_suppliers
        post :send_invites
        post :award
        post :cancel
      end
    end
    get 'estoque-minimo', to: 'reorder_points#index', as: :reorder_points
    patch 'estoque-minimo', to: 'reorder_points#update_all', as: :update_all_reorder_points
  end
  get 'cotacao/:token', to: 'purchasing/supplier_quotes#show', as: :supplier_quote
  patch 'cotacao/:token', to: 'purchasing/supplier_quotes#update'

  namespace :operations do
    get :inventory, to: 'inventory#index'
    post 'inventory/adjust', to: 'inventory#adjust', as: :adjust_inventory
    scope ':kind', constraints: { kind: /purchase|sale/ } do
      resources :documents, only: %i[index new create show] do
        patch :confirm, on: :member
        patch :cancel, on: :member
      end
    end
  end

  namespace :finance do
    resources :receivables, only: :index do
      patch :pay, on: :member
      patch :reverse, on: :member
    end
    resources :payables, only: :index do
      patch :pay, on: :member
      patch :reverse, on: :member
    end
    resources :cash_entries, only: :index
  end

  resources :stocks do
    member do
      patch :apply_discount
    end
    get :null_stock_details, on: :collection
  end
  resources :revenue_estimations
  resources :accounts
  resources :purchase_products
  resources :stores
  get 'set_locale', to: 'locales#set_locale'
  get 'purchase_products_defer', to: 'purchase_products#index_defer'
  get 'inventory_view', to: 'purchase_products#inventory_view', as: 'inventory_view'
  post 'save_inventory', to: 'purchase_products#save_inventory', as: 'save_inventory'
  get 'reports/daily_sale', to: 'reports#daily_sale'
  get 'reports/all_reports', to: 'reports#all_reports', as: 'all_reports'
  get 'reports/payment', to: 'reports#payment', as: 'payment'
  get 'reports/top_selling_products', to: 'reports#top_selling_products', as: 'top_selling_products'
  resources :purchases
  resources :suppliers
  resources :sales
  get 'sales_defer', to: 'sales#index_defer'
  get 'insert_orders', to: 'sales#insert_orders', as: 'insert_orders'
  post 'save_orders', to: 'sales#save_orders', as: 'save_orders'
  get 'stock_transfer', to: 'purchase_products#stock_transfer', as: 'stock_transfer'
  post 'save_stock_transfer', to: 'purchase_products#save_stock_transfer', as: 'save_stock_transfer'
  resources :sale_products
  resources :products do
    member do
      delete :destroy_from_index
      get 'download_qr_code'
      get 'scan_qr_code'  # Page with camera scanner
      post 'update_stock_from_qr' # Endpoint to update stock
      get :qr_code
    end
    collection do
      get :product_print_tags
      post :print_tags
      post :print_tags_by_skus
    end
  end
  resources :bling_data, only: %i[index show]
  get 'products_defer', to: 'products#index_defer'
  get 'products_tags_defer', to: 'products#tags_index_defer'
  get '/products/:id/duplicate', to: 'products#duplicate', as: 'meeting_duplicate'
  get '/products/:id/update_active', to: 'products#update_active', as: 'update_product_active'
  resources :items, only: [] do
    member do
      patch :update_status
    end
  end

  resources :customers do
    collection do
      post :import
    end
  end

  get '/home/last_updates', to: 'home#last_updates', as: 'home_last_updates'
  get '/integrations/index', to: 'integrations#index', as: 'integrations_list'

  resources :categories
  resources :groups
  resources :group_products
  get 'group_lists', to: 'groups#show_group_product', as: 'show_group_product'
  get 'confection_lists', to: 'groups#show_product_confection', as: 'show_product_confection'
  get 'orders_control', to: 'orders_control#show_orders_control', as: 'show_orders_control'
  get 'pending_orders', to: 'orders_control#show_pending_orders', as: 'show_pending_orders'
  get 'pending_product_planning', to: 'orders_control#show_pending_product_planning', as: 'show_pending_product_planning'
  get 'orders_products_stock', to: 'orders_control#show_orders_products_stock', as: 'show_orders_products_stock'
  get 'orders_business_day', to: 'orders_control#show_orders_business_day', as: 'show_orders_business_day'
  get '/orders/post_mail_control', to: 'orders_control#post_mail_control', as: 'show_post_mail_control'
  post 'orders_control/import_post_mail' => 'orders_control#import_post_mail', as: 'import_post_mail'

  get 'bling_order_items', to: 'bling_order_items#index'

  resources :checkout_orders, only: [:index] do
    collection do
      post :process_file
      post :update_selected_orders
    end
  end

  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      get 'bling/pedidos', to: 'bling/orders#show', as: 'show_bling_orders'
      get 'bling/get-token' => 'bling/orders#get_token'
      get 'products/:custom_id', to: 'products#show', as: 'show'
      get 'sale_products/:id', to: 'products#show_product', as: 'show_product'
      get 'products', to: 'products#index', as: 'index'
      get 'account/:id/checkout_orders/:package_id', to: 'checkout/orders#find_order'
      post 'purchase_products/add_products', to: 'purchase_products#add_products', as: 'add_products'
      post 'sale_products/remove_products', to: 'sale_products#remove_products', as: 'remove_products'
      post 'purchase_products/add_inventory_quantity', to: 'purchase_products#add_inventory_quantity',
                                                       as: 'add_inventory_quantity'
      get 'products/find_by_sku/:sku', to: 'products#find_by_sku', as: 'find_product_by_sku'
      get 'products/:id/show_by_id', to: 'products#show_by_id', as: 'show_product_by_id'
      post 'bling/stock', to: 'bling#update_stock'
    end
  end
  root to: 'home#index'
  
  resources :accounts do
    resources :productions do
      member do
        get :verify
      end
    end
  end

  resources :warehouses

  resources :bling_order_items do
    collection do
      get :export_csv
    end
  end

  get 'dashboards/revenue_target_report', to: 'dashboards#revenue_target_report', as: 'dashboards_revenue_target_report'

  resources :bling_order_items do
    collection do
      get :export_csv
    end
  end

  get 'dashboards/status_summary', to: 'dashboards#status_summary', as: 'dashboards_status_summary'

  resources :bling_module_situations

  get 'qr_scanner', to: 'qr_scanner#index', as: 'qr_scanner'

end
