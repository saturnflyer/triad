require "triad/version"
require "concurrent/hash"

class Triad
  include Enumerable

  class InvalidAddition < StandardError; end

  class ItemNotPresent < StandardError; end

  # Each record holds the index entries (arrays of keys) it was filed under so it
  # can be removed from them even if its descriptor or value has since been mutated.
  Record = Struct.new(:descriptor, :value, :descriptor_keys, :value_keys)
  private_constant :Record

  # storage is {key => Record}, the indexes are {descriptor or value => [keys]}
  def initialize
    @storage = Concurrent::Hash.new
    @descriptor_index = Concurrent::Hash.new
    @value_index = Concurrent::Hash.new
  end
  attr_reader :storage, :descriptor_index, :value_index
  private :storage, :descriptor_index, :value_index

  # Return the keys for a given descriptor or value
  def keys(arg = nil)
    if arg.nil?
      storage.keys
    else
      matching_keys(arg).dup
    end
  end

  # Return the descriptors for a given key or value
  def descriptors(arg = nil)
    if arg.nil?
      storage.map { |_, record| record.descriptor }
    else
      matching_keys(arg).map { |key| storage[key].descriptor }
    end
  end

  # Return the values for a given key or descriptor
  def values(arg = :__no_argument_given__)
    if :__no_argument_given__.equal?(arg)
      # Hash copies String keys, so read the original objects from storage
      value_index.values.map { |keys| storage[keys.first].value }
    else
      matching_keys(arg).map { |key| storage[key].value }
    end
  end

  # Add new entries to the object
  def <<(array)
    raise InvalidAddition.new("your array length must be 3") if array.length != 3
    array_key = array.fetch(0)
    raise InvalidAddition.new("the provided key must be a Symbol") unless array_key.is_a?(Symbol)
    raise InvalidAddition.new("the provided key already exists") if key_exists?(array_key)

    array_descriptor = array.fetch(1)
    raise InvalidAddition.new("the provided descriptor must be a String") unless array_descriptor.is_a?(String)
    array_value = array.fetch(2)

    add_to_storage(array_key, array_descriptor, array_value)
    self
  end

  # Alter the descriptor and value in-place for the given key
  def update(key, descriptor, value)
    raise InvalidAddition.new("the provided descriptor cannot be nil") if descriptor.nil?
    remove_from_indices(key)
    add_to_storage(key, descriptor, value)
    self
  end

  def each
    storage.each do |key, record|
      yield key, record.descriptor, record.value
    end
  end

  private

  def add_to_storage(key, descriptor, value)
    descriptor_keys = (descriptor_index[descriptor] ||= [])
    value_keys = (value_index[value] ||= [])
    storage[key] = Record.new(descriptor, value, descriptor_keys, value_keys)
    descriptor_keys << key
    value_keys << key
  end

  def remove_from_indices(key)
    record = storage[key]
    return unless record

    remove_from_index(descriptor_index, record.descriptor, record.descriptor_keys, key)
    remove_from_index(value_index, record.value, record.value_keys, key)
  end

  def remove_from_index(index, indexed, keys, key)
    if keys.size > 1
      keys.delete(key)
    elsif index[indexed].equal?(keys)
      index.delete(indexed)
    else
      # The indexed object was mutated and no longer hashes to its own entry
      index.delete_if { |_, entry| entry.equal?(keys) }
    end
  end

  def key_exists?(key)
    storage.key?(key)
  end

  # Returns the index's own array when matching a descriptor or value, so
  # callers must not expose it.
  def matching_keys(interest)
    return [interest] if key_exists?(interest)

    descriptor_index[interest] || value_index[interest] || raise(ItemNotPresent.new)
  end
end
