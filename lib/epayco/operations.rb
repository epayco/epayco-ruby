module Epayco
  module Operations
    module ClassMethods

      private

      # Un identificador requerido (uid, type, ...) debe ser no nil y no vacío.
      # Antes, "/api/v1/customer/" + nil lanzaba TypeError ("no implicit
      # conversion of nil into String") sin indicar qué parámetro faltaba, y
      # sin que el SDK llegara a enviar la petición. Ahora es un Epayco::Error
      # (103) controlable por el integrador. Devuelve el valor como String.
      def require_id!(value)
        if value.nil? || value.to_s.strip.empty?
          raise Epayco::Error.new('103', Epayco.lang)
        end
        value.to_s
      end

      # Las URLs de varias operaciones concatenan Epayco.apiKey: validar las
      # credenciales antes evita el mismo TypeError con llaves nil.
      def require_credentials!
        if !Epayco.apiKey || !Epayco.privateKey || !Epayco.lang
          raise Epayco::Error.new('100', Epayco.lang)
        end
      end

      # Action create
      def create params={}, extra=nil
        dt=false
        apify = false
        cashdata = false
        if self.url == "token"
          url = "/v1/tokens"
        elsif self.url == "customers"
          url = "/payment/v1/customer/create"
        elsif self.url == "plan"
          url = "/recurring/v1/plan/create"
        elsif self.url == "subscriptions"
          url = "/recurring/v1/subscription/create"
        elsif self.url == "bank"
          url = "/pagos/debitos.json"
        elsif self.url == "safetypay"
          apify = true
          url = "/payment/process/safetypay"
        elsif self.url == "cash"
          cashdata = true
          if extra.downcase == 'baloto'
            raise Error.new('109', Epayco.lang)
          end
          methods_payment = Epayco.request :get, "/payment/cash/entities", extra, {}, false, false, dt, true, false
          
          if(methods_payment[:success].nil? || !methods_payment[:success])
            raise Error.new('104', Epayco.lang)
          end

          if methods_payment[:data].nil? || !methods_payment[:data].kind_of?(Array) 
            raise Error.new('106', Epayco.lang)
          end
          entities = methods_payment[:data].map do |item|
            item[:name].gsub(/\s+/, "").downcase
          end
          if !entities.include? extra.downcase
            raise Error.new('109', Epayco.lang)
          end 
          url = "/v2/efectivo/" + extra
        elsif self.url == "charge"
          url = "/payment/v1/charge/create"
        elsif self.url == "daviplata"
          url = "/payment/process/daviplata"
          apify = true
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify, false
        deliver(raw, __method__)
      end

      # Action retrieve from id
      def get uid, params={}, extra=nil
        require_credentials!
        uid = require_id!(uid)
        switch = self.switch;
        cashdata=false
        dt=false
        subs = false;
        if self.url == "customers"
          #url = "/payment/v1/customer/" + Epayco.apiKey + "/" + uid
          url = "/api/v1/customer/" + uid
          subs = true
        elsif self.url == "plan"
          url = "/recurring/v1/plan/" + Epayco.apiKey + "/" + uid
        elsif self.url == "subscriptions"
          url = "/recurring/v1/subscription/" + uid + "/" + Epayco.apiKey
        elsif self.url == "bank"
          url = "/pse/transactioninfomation.json?transactionID=" + uid + "&public_key=" + Epayco.apiKey
          switch = true
        elsif self.url == "cash" || self.url == "charge"
          url = "/transaction/response.json?ref_payco=" + uid + "&public_key=" + Epayco.apiKey
          switch = true
        end
        raw = Epayco.request :get, url, extra, params, switch, cashdata, dt, apify = false, subs
        deliver(raw, __method__)
      end

      # Action update
      def update uid, params={}, extra=nil
        require_credentials!
        uid = require_id!(uid)
        cashdata=false
        dt=false
        if self.url == "customers"
          url = "/payment/v1/customer/edit/" + Epayco.apiKey + "/" + uid
        elsif self.url == "plan"
          url = "/recurring/v1/plan/edit/" + uid
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end

          # Action update token
      def updatetoken params={}, extra=nil
        if self.url == "customers"
          url = "/payment/v1/customer/reasign/card/default"
          cashdata = false
          dt = true
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end

      def delatetetoken params={}, extra=nil
        if self.url == "customers"
          url = "/v1/remove/token"
          cashdata = false
          dt = true
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end
      
      def addtoken params={}, extra=nil
        if self.url == "customers"
          url = "/v1/customer/add/token"
          cashdata = false
          dt = true
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end

      def getCustomer type, uid, extra=nil
        type = require_id!(type)
        uid = require_id!(uid)
        if self.url == "customers"
          url = "/payment/v1/customer/find?" + type + "=" + uid
          #url = '/api/v1/customer/'+ uid
          cashdata = false
          dt = true
          apify = false
          subs = false
        end
        raw = Epayco.request :get, url, extra, {}, switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end

      # Action retrieve all documents from user
      def list params={}, extra=nil
        require_credentials!
        newParmas={}
        cashdata=false
        dt=false
        subs = false;
        if self.url == "customers"
          page = params[:page] || nil
          per_page = params[:perPage] || nil
          url = (page && per_page) ? "/payment/v1/customers/?page=#{page}&perPage=#{per_page}" : "/payment/v1/customers/" + Epayco.apiKey + "/"
          #url =  "/api/v1/customer"
          #newParmas[:currentPage] = page
          newParmas[:page] = page
          newParmas[:perPage] = per_page
          subs = false;
        elsif self.url == "plan"
          url = "/recurring/v1/plans/" + Epayco.apiKey
        elsif self.url == "subscriptions"
          url = "/recurring/v1/subscriptions/" + Epayco.apiKey
        elsif self.url == "bank"
          url = "/pse/bancos.json?public_key=" + Epayco.apiKey + "&test=" + (Epayco.test ? "TRUE" : "FALSE")
        end
        raw = Epayco.request :get, url, extra, newParmas, self.switch, cashdata, dt, apify = false, subs
        deliver(raw, __method__)
      end

      # Remove data from api
      def delete uid, params={}, extra=nil
        require_credentials!
        uid = require_id!(uid)
        cashdata=false
        dt=false
        if self.url == "plan"
          url = "/recurring/v1/plan/remove/" + Epayco.apiKey + "/" + uid
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end

      # Cance subscription
      def cancel uid, params={}, extra=nil
        require_credentials!
        uid = require_id!(uid)
        cashdata=false
        dt=false
        params["id"] = uid
        params["public_key"] = Epayco.apiKey
        if self.url == "subscriptions"
          url = "/recurring/v1/subscription/cancel"
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end

      def charge params={}, extra=nil
        cashdata=false
        dt=false
        if self.url == "subscriptions"
          url = "/payment/v1/charge/subscription/create"
        end
        raw = Epayco.request :post, url, extra, params, self.switch, cashdata, dt, apify = false, subs = false
        deliver(raw, __method__)
      end

      def confirm params={}
        cashdata=false
        dt=false
        apify=true
        if self.url == "daviplata"
          url = "/payment/confirm/daviplata"
        end
        raw = Epayco.request :post, url, nil, params, self.switch, cashdata, dt, apify, false
        deliver(raw, __method__)
      end


    end

    # Export methods
    def self.included(base)
      base.extend(ClassMethods)
    end
  end
end
