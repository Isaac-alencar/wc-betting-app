admin = User.find_or_create_by!(email: "admin@bolao.dev") do |u|
  u.name  = "Admin"
  u.admin = true
end

puts "Admin: #{admin.email}"
puts "Magic link: http://localhost:3000/auth/verify?token=#{admin.magic_links.create!(expires_at: 1.hour.from_now).token}"
