# Simple test program to verify parallel compilation
puts "Hello from Crystal with parallel compilation!"

class Calculator
  def self.fibonacci(n : Int32) : Int64
    return n.to_i64 if n <= 1
    fibonacci(n - 1) + fibonacci(n - 2)
  end
end

# Calculate some fibonacci numbers
(0..10).each do |i|
  result = Calculator.fibonacci(i)
  puts "fib(#{i}) = #{result}"
end

puts "\nCompilation mode test complete!"
