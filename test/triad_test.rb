require_relative "test_helper"

describe Triad, "#<<" do
  let(:triad) { Triad.new }

  it "shovels 3 item arrays" do
    assert triad << [:test, "Test", Object.new]
  end

  it "rejects arrays with more than 3 items" do
    error = assert_raises(Triad::InvalidAddition) {
      triad << [:test, "Test", Object.new, "Other"]
    }
    assert_match(/array length must be 3/, error.message)
  end

  it "rejects arrays with fewer than 3 items" do
    assert_raises(Triad::InvalidAddition) {
      triad << [:test, "Test"]
    }
  end

  it "rejects arrays with an existing key" do
    triad << [:test, "Test", Object.new]
    error = assert_raises(Triad::InvalidAddition) {
      triad << [:test, "More", Object.new]
    }
    assert_match(/key already exists/, error.message)
  end

  it "accepts strings as values" do
    object = "a string as an value"
    triad << [:key, "Descriptor", object]
    assert_equal [object], triad.values(:key)
  end

  it "rejects keys that are not Symbols" do
    error = assert_raises(Triad::InvalidAddition) {
      triad << ["key", "Descriptor", Object.new]
    }
    assert_match(/must be a Symbol/, error.message)
  end

  it "rejects descriptors that are not Strings" do
    error = assert_raises(Triad::InvalidAddition) {
      triad << [:key, :Descriptor, Object.new]
    }
    assert_match(/must be a String/, error.message)
  end
end

describe Triad, "#update" do
  let(:triad) { Triad.new }

  it "updates a descriptor and object for the given key" do
    object = Object.new
    triad << [:test, "Test", object]
    assert_equal ["Test"], triad.descriptors(:test)
    triad.update(:test, "Updated", Object.new)
    assert_equal ["Updated"], triad.descriptors(:test)
  end

  it "allows a nil object" do
    triad << [:test, "Test", nil]
    assert_equal ["Test"], triad.descriptors(:test)
    triad.update(:test, "Updated", nil)
    assert_equal ["Updated"], triad.descriptors(:test)
  end

  it "does not allow a nil descriptor" do
    err = assert_raises(Triad::InvalidAddition) {
      triad.update(:test, nil, Object.new)
    }
    assert_equal "the provided descriptor cannot be nil", err.message
  end

  it "returns the triad" do
    expect(triad.update(:test, "Test", 1)).must_be_same_as triad
  end

  it "forgets the previous descriptor and value" do
    triad << [:test, "Test", 1]
    triad.update(:test, "Updated", 2)
    expect { triad.keys("Test") }.must_raise Triad::ItemNotPresent
    expect { triad.keys(1) }.must_raise Triad::ItemNotPresent
    expect(triad.values).must_equal [2]
  end

  it "keeps other keys sharing the previous descriptor and value" do
    triad << [:one, "Same", 1] << [:two, "Same", 1]
    triad.update(:one, "Updated", 2)
    expect(triad.keys("Same")).must_equal [:two]
    expect(triad.keys(1)).must_equal [:two]
  end

  it "forgets a previous value which was mutated" do
    value = [1]
    triad << [:test, "Test", value]
    value << 2
    triad.update(:test, "Test", 5)
    expect(triad.values).must_equal [5]
  end

  it "forgets a previous descriptor which was mutated" do
    descriptor = +"Test"
    triad << [:test, descriptor, 1]
    descriptor << " mutated"
    triad.update(:test, "Updated", 1)
    expect { triad.keys("Test") }.must_raise Triad::ItemNotPresent
  end

  it "keeps another key whose value equals a mutated previous value" do
    value = [1]
    triad << [:one, "One", value] << [:two, "Two", [1, 2]]
    value << 2
    triad.update(:one, "One", 5)
    expect(triad.keys([1, 2])).must_equal [:two]
  end
end

describe Triad, "#keys" do
  let(:user) { Object.new }
  let(:triad) {
    tri = Triad.new
    tri << [:admin, "Admin", user]
    tri
  }

  it "returns the key for the given descriptor" do
    assert_equal [:admin], triad.keys("Admin")
  end

  it "returns the key for the given value" do
    assert_equal [:admin], triad.keys(user)
  end

  it "returns the keys for the given key" do
    assert_equal [:admin], triad.keys(:admin)
  end

  it "returns every key sharing a descriptor or value" do
    triad << [:other, "Admin", user]
    expect(triad.keys("Admin")).must_equal [:admin, :other]
    expect(triad.keys(user)).must_equal [:admin, :other]
  end

  it "returns an array which is safe to alter" do
    triad.keys("Admin").clear
    triad.keys(user).clear
    expect(triad.keys("Admin")).must_equal [:admin]
    expect(triad.keys(user)).must_equal [:admin]
  end

  it "returns all keys when given no argument" do
    triad << [:other, "Other", user]
    assert_equal [:admin, :other], triad.keys
  end

  it "errors when the given key is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.keys(:invalid_key)
    }
  end

  it "errors when the given descriptor is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.keys("Invalid Descriptor")
    }
  end

  it "errors when the given value is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.keys(Object.new)
    }
  end
end

describe Triad, "#descriptors" do
  let(:user) { Object.new }
  let(:triad) {
    tri = Triad.new
    tri << [:admin, "Admin", user]
    tri
  }

  it "returns the descriptor for the given key" do
    assert_equal ["Admin"], triad.descriptors(:admin)
  end

  it "returns the descriptor for the given value" do
    assert_equal ["Admin"], triad.descriptors(user)
  end

  it "returns the descriptors for the given descriptor" do
    assert_equal ["Admin"], triad.descriptors("Admin")
  end

  it "returns all descriptors when given no argument" do
    triad << [:other, "Other", user]
    assert_equal ["Admin", "Other"], triad.descriptors
  end

  it "errors when the given descriptor is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.descriptors("Not Present")
    }
  end

  it "errors when the given key is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.descriptors(:invalid_key)
    }
  end

  it "errors when the given value is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.descriptors(Object.new)
    }
  end

  it "assumes nil is a value" do
    triad.update(:admin, "Admin", nil)
    assert_equal ["Admin"], triad.descriptors(:admin)
  end
end

describe Triad, "#values" do
  let(:user) { Object.new }
  let(:triad) {
    tri = Triad.new
    tri << [:admin, "Admin", user]
    tri
  }

  it "returns the value for the given key" do
    assert_equal [user], triad.values(:admin)
  end

  it "returns the value for the given descriptor" do
    assert_equal [user], triad.values("Admin")
  end

  it "returns the original value objects when given no argument" do
    value = +"value"
    triad = Triad.new << [:test, "Test", value]
    expect(triad.values.first).must_be_same_as value
  end

  it "returns all values when given no argument" do
    triad << [:other, "Other", user]
    assert_equal [user], triad.values
  end

  it "errors when the given key is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.values(:invalid_key)
    }
  end

  it "errors when the given descriptor is not found" do
    assert_raises(Triad::ItemNotPresent) {
      triad.values("Invalid Descriptor")
    }
  end
end

describe Triad, "enumeration" do
  let(:user) { Object.new }
  let(:triad) {
    tri = Triad.new
    tri << [:admin, "Admin", user]
    tri
  }
  it "yields each triad as 3 block variables" do
    result = +""
    triad.each do |key, descriptor, value|
      result << "key: #{key}, descriptor: #{descriptor}, value: #{value.class.name}"
    end
    assert_equal "key: admin, descriptor: Admin, value: Object", result
  end
end
