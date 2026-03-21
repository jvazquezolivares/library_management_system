# Idempotent seed file — safe to run multiple times
puts "Seeding database..."

# ── Users ──────────────────────────────────────────────────────────────────────
User.find_or_create_by!(email: "librarian@library.com") do |u|
  u.password = "password123"
  u.user_type = :librarian
end

members = (1..3).map do |i|
  User.find_or_create_by!(email: "member#{i}@library.com") do |u|
    u.password = "password123"
    u.user_type = :member
  end
end

# ── Books (30 titles with real ISBNs for OpenLibrary covers) ───────────────────
books_data = [
  { title: "The Great Gatsby",              author: "F. Scott Fitzgerald",  genre: "Classic",       isbn: "9780743273565", total_copies: 4 },
  { title: "To Kill a Mockingbird",         author: "Harper Lee",           genre: "Classic",       isbn: "9780061935466", total_copies: 3 },
  { title: "1984",                          author: "George Orwell",        genre: "Dystopian",     isbn: "9780451524935", total_copies: 5 },
  { title: "Pride and Prejudice",           author: "Jane Austen",          genre: "Romance",       isbn: "9780141439518", total_copies: 3 },
  { title: "The Catcher in the Rye",        author: "J.D. Salinger",        genre: "Classic",       isbn: "9780316769174", total_copies: 2 },
  { title: "Brave New World",               author: "Aldous Huxley",        genre: "Dystopian",     isbn: "9780060850524", total_copies: 3 },
  { title: "The Hobbit",                    author: "J.R.R. Tolkien",       genre: "Fantasy",       isbn: "9780547928227", total_copies: 4 },
  { title: "Harry Potter and the Sorcerer's Stone", author: "J.K. Rowling", genre: "Fantasy",      isbn: "9780439708180", total_copies: 5 },
  { title: "The Lord of the Rings",         author: "J.R.R. Tolkien",       genre: "Fantasy",       isbn: "9780544003415", total_copies: 3 },
  { title: "Animal Farm",                   author: "George Orwell",        genre: "Satire",        isbn: "9780451526342", total_copies: 4 },
  { title: "The Alchemist",                 author: "Paulo Coelho",         genre: "Fiction",       isbn: "9780062315007", total_copies: 3 },
  { title: "Fahrenheit 451",               author: "Ray Bradbury",         genre: "Dystopian",     isbn: "9781451673319", total_copies: 3 },
  { title: "Jane Eyre",                     author: "Charlotte Brontë",     genre: "Classic",       isbn: "9780141441146", total_copies: 2 },
  { title: "Wuthering Heights",             author: "Emily Brontë",         genre: "Classic",       isbn: "9780141439556", total_copies: 2 },
  { title: "The Picture of Dorian Gray",    author: "Oscar Wilde",          genre: "Classic",       isbn: "9780141439570", total_copies: 3 },
  { title: "Crime and Punishment",          author: "Fyodor Dostoevsky",    genre: "Classic",       isbn: "9780140449136", total_copies: 2 },
  { title: "The Brothers Karamazov",        author: "Fyodor Dostoevsky",    genre: "Classic",       isbn: "9780374528379", total_copies: 2 },
  { title: "Anna Karenina",                 author: "Leo Tolstoy",          genre: "Classic",       isbn: "9780143035008", total_copies: 2 },
  { title: "Don Quixote",                   author: "Miguel de Cervantes",  genre: "Classic",       isbn: "9780060934347", total_copies: 2 },
  { title: "Moby Dick",                     author: "Herman Melville",      genre: "Adventure",     isbn: "9780142437247", total_copies: 2 },
  { title: "The Odyssey",                   author: "Homer",                genre: "Epic",          isbn: "9780140268867", total_copies: 3 },
  { title: "Hamlet",                        author: "William Shakespeare",  genre: "Drama",         isbn: "9780743477123", total_copies: 4 },
  { title: "Macbeth",                       author: "William Shakespeare",  genre: "Drama",         isbn: "9780743477109", total_copies: 4 },
  { title: "The Divine Comedy",             author: "Dante Alighieri",      genre: "Epic",          isbn: "9780142437223", total_copies: 2 },
  { title: "Dune",                          author: "Frank Herbert",        genre: "Sci-Fi",        isbn: "9780441013593", total_copies: 4 },
  { title: "Ender's Game",                  author: "Orson Scott Card",     genre: "Sci-Fi",        isbn: "9780812550702", total_copies: 3 },
  { title: "The Hitchhiker's Guide to the Galaxy", author: "Douglas Adams", genre: "Sci-Fi",       isbn: "9780345391803", total_copies: 4 },
  { title: "Neuromancer",                   author: "William Gibson",       genre: "Sci-Fi",        isbn: "9780441569595", total_copies: 2 },
  { title: "Foundation",                    author: "Isaac Asimov",         genre: "Sci-Fi",        isbn: "9780553293357", total_copies: 3 },
  { title: "The Handmaid's Tale",           author: "Margaret Atwood",      genre: "Dystopian",     isbn: "9780385490818", total_copies: 3 },
]

books = books_data.map do |attrs|
  Book.find_or_create_by!(isbn: attrs[:isbn]) do |b|
    b.title           = attrs[:title]
    b.author          = attrs[:author]
    b.genre           = attrs[:genre]
    b.total_copies    = attrs[:total_copies]
    b.available_copies = attrs[:total_copies]
  end
end

# ── Borrowings ─────────────────────────────────────────────────────────────────
# Active borrowing — member1 has book[0]
unless Borrowing.active.exists?(member_id: members[0].id, book_id: books[0].id)
  Borrowing.create!(
    member:      members[0],
    book:        books[0],
    borrowed_at: 5.days.ago,
    due_at:      9.days.from_now
  )
  books[0].decrement!(:available_copies)
end

# Active borrowing — member2 has book[1]
unless Borrowing.active.exists?(member_id: members[1].id, book_id: books[1].id)
  Borrowing.create!(
    member:      members[1],
    book:        books[1],
    borrowed_at: 3.days.ago,
    due_at:      11.days.from_now
  )
  books[1].decrement!(:available_copies)
end

# Overdue borrowing — member3 has book[2], due 5 days ago
unless Borrowing.active.exists?(member_id: members[2].id, book_id: books[2].id)
  Borrowing.create!(
    member:      members[2],
    book:        books[2],
    borrowed_at: 20.days.ago,
    due_at:      5.days.ago
  )
  books[2].decrement!(:available_copies)
end

# Returned borrowing — member1 previously borrowed book[3]
unless Borrowing.exists?(member_id: members[0].id, book_id: books[3].id)
  Borrowing.create!(
    member:      members[0],
    book:        books[3],
    borrowed_at: 30.days.ago,
    due_at:      16.days.ago,
    returned_at: 14.days.ago
  )
end

puts ""
puts "✅ Seed complete!"
puts ""
puts "Demo credentials:"
puts "  Librarian: librarian@library.com / password123"
puts "  Member 1:  member1@library.com   / password123"
puts "  Member 2:  member2@library.com   / password123"
puts "  Member 3:  member3@library.com   / password123  (has overdue borrowing)"
puts ""
puts "  Books seeded: #{Book.count}"
puts "  Active borrowings: #{Borrowing.active.count}"
puts "  Overdue borrowings: #{Borrowing.overdue.count}"
