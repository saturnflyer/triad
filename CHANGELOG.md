# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.1] - Unreleased

## [1.1.0] - 2026-12-26

### Changed

- Faster lookups by key, descriptor, and value (65b789a)
- Triad#update returns the triad (65b789a)

### Fixed

- Triad#update removes index entries for mutated descriptors and values (65b789a)
- Triad#values without an argument returns the original String objects (65b789a)
