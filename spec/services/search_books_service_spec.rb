require 'rails_helper'

RSpec.describe SearchBooksService do
  describe ".call" do
    let!(:ruby_book)   { create(:book, title: "Ruby Programming", author: "Matz",        genre: "Technology") }
    let!(:rails_book)  { create(:book, title: "Rails in Action",  author: "Ryan Bigg",   genre: "Technology") }
    let!(:fiction_book) { create(:book, title: "Great Expectations", author: "Dickens",   genre: "Classic Fiction") }

    context "when query is blank" do
      it "returns all books when query is nil" do
        result = SearchBooksService.call(nil)
        expect(result).to include(ruby_book, rails_book, fiction_book)
      end

      it "returns all books when query is an empty string" do
        result = SearchBooksService.call("")
        expect(result).to include(ruby_book, rails_book, fiction_book)
      end

      it "returns all books when query is whitespace only" do
        result = SearchBooksService.call("   ")
        expect(result).to include(ruby_book, rails_book, fiction_book)
      end
    end

    context "case-insensitive matching" do
      it "matches on title regardless of case" do
        result = SearchBooksService.call("ruby")
        expect(result).to include(ruby_book)
        expect(result).not_to include(rails_book, fiction_book)
      end

      it "matches on author regardless of case" do
        result = SearchBooksService.call("RYAN BIGG")
        expect(result).to include(rails_book)
        expect(result).not_to include(ruby_book, fiction_book)
      end

      it "matches on genre regardless of case" do
        result = SearchBooksService.call("classic fiction")
        expect(result).to include(fiction_book)
        expect(result).not_to include(ruby_book, rails_book)
      end
    end

    context "special character escaping" do
      it "treats '%' as a literal character and does not cause SQL errors" do
        create(:book, title: "100% Effective Ruby")
        expect { SearchBooksService.call("%") }.not_to raise_error
      end

      it "returns the book whose title contains '%'" do
        percent_book = create(:book, title: "100% Effective Ruby")
        result = SearchBooksService.call("%")
        expect(result).to include(percent_book)
        expect(result).not_to include(ruby_book, rails_book, fiction_book)
      end

      it "treats '_' as a literal character, not a wildcard" do
        underscore_book = create(:book, title: "snake_case Guide")
        result = SearchBooksService.call("snake_case")
        expect(result).to include(underscore_book)
        # A single _ as wildcard would match any single character; ensure it
        # doesn't accidentally match unrelated books
        expect(result).not_to include(ruby_book, rails_book, fiction_book)
      end
    end

    context "when no books match" do
      it "returns an empty relation" do
        result = SearchBooksService.call("zzznomatch")
        expect(result).to be_empty
      end
    end
  end
end
