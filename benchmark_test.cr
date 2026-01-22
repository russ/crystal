# A moderately complex test program to benchmark compilation
# This simulates a real-world application with multiple modules

module Database
  abstract class Connection
    abstract def query(sql : String) : Array(Hash(String, String))
    abstract def execute(sql : String) : Int32
  end

  class PostgresConnection < Connection
    def initialize(@host : String, @port : Int32)
    end

    def query(sql : String) : Array(Hash(String, String))
      # Simulate complex query logic
      results = [] of Hash(String, String)
      100.times do |i|
        results << {"id" => i.to_s, "data" => "value#{i}"}
      end
      results
    end

    def execute(sql : String) : Int32
      # Simulate execution
      sql.size
    end
  end
end

module Web
  abstract class Controller
    abstract def handle(request : Request) : Response
  end

  class Request
    property path : String
    property method : String
    property headers : Hash(String, String)
    property body : String

    def initialize(@path, @method = "GET")
      @headers = {} of String => String
      @body = ""
    end
  end

  class Response
    property status : Int32
    property body : String
    property headers : Hash(String, String)

    def initialize(@status = 200, @body = "")
      @headers = {"Content-Type" => "text/html"}
    end
  end

  class UserController < Controller
    def initialize(@db : Database::Connection)
    end

    def handle(request : Request) : Response
      case request.path
      when "/users"
        list_users
      when /\/users\/(\d+)/
        show_user($1.to_i)
      else
        Response.new(404, "Not Found")
      end
    end

    private def list_users
      users = @db.query("SELECT * FROM users")
      html = users.map { |u| "<li>#{u["id"]}: #{u["data"]}</li>" }.join
      Response.new(200, "<ul>#{html}</ul>")
    end

    private def show_user(id : Int32)
      users = @db.query("SELECT * FROM users WHERE id = #{id}")
      if user = users.first?
        Response.new(200, "<h1>User #{user["id"]}</h1><p>#{user["data"]}</p>")
      else
        Response.new(404, "User not found")
      end
    end
  end
end

module Auth
  class User
    property id : Int32
    property email : String
    property password_hash : String

    def initialize(@id, @email, @password_hash)
    end

    def authenticate(password : String) : Bool
      # Simulate password checking
      password_hash == hash_password(password)
    end

    private def hash_password(password : String) : String
      # Simple hash simulation
      password.chars.map(&.ord).sum.to_s
    end
  end

  class Session
    property user : User?
    property token : String
    property expires_at : Time

    def initialize(@user = nil)
      @token = Random::Secure.hex(32)
      @expires_at = Time.utc + 1.hour
    end

    def valid? : Bool
      Time.utc < @expires_at && !user.nil?
    end
  end
end

module Business
  class Order
    property id : Int32
    property user_id : Int32
    property items : Array(OrderItem)
    property total : Float64

    def initialize(@id, @user_id)
      @items = [] of OrderItem
      @total = 0.0
    end

    def add_item(item : OrderItem)
      @items << item
      @total += item.price * item.quantity
    end

    def process
      # Simulate order processing
      raise "Cannot process empty order" if @items.empty?
      @items.each do |item|
        puts "Processing item: #{item.name} x#{item.quantity}"
      end
    end
  end

  class OrderItem
    property name : String
    property price : Float64
    property quantity : Int32

    def initialize(@name, @price, @quantity = 1)
    end
  end

  class ShoppingCart
    property items : Array(OrderItem)

    def initialize
      @items = [] of OrderItem
    end

    def add(name : String, price : Float64, quantity : Int32 = 1)
      if existing = @items.find { |i| i.name == name }
        existing.quantity += quantity
      else
        @items << OrderItem.new(name, price, quantity)
      end
    end

    def total : Float64
      @items.sum { |i| i.price * i.quantity }
    end

    def checkout(user_id : Int32) : Order
      order = Order.new(Random.rand(1000..9999), user_id)
      @items.each { |item| order.add_item(item) }
      order
    end
  end
end

# Main application
class Application
  def initialize
    @db = Database::PostgresConnection.new("localhost", 5432)
    @users = {} of Int32 => Auth::User
    @sessions = {} of String => Auth::Session
  end

  def run
    puts "Starting application..."

    # Create some test users
    10.times do |i|
      user = Auth::User.new(i, "user#{i}@example.com", "hash#{i}")
      @users[i] = user
    end

    # Simulate web requests
    controller = Web::UserController.new(@db)
    request = Web::Request.new("/users")
    response = controller.handle(request)
    puts "Response status: #{response.status}"

    # Simulate shopping
    cart = Business::ShoppingCart.new
    cart.add("Widget", 29.99, 2)
    cart.add("Gadget", 49.99, 1)
    cart.add("Doohickey", 9.99, 5)

    puts "Cart total: $#{cart.total}"

    order = cart.checkout(1)
    order.process

    puts "Application finished"
  end
end

app = Application.new
app.run
