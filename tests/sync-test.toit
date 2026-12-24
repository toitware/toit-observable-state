// Copyright (C) 2026 Toit contributors.
// Use of this source code is governed by a Zero-Clause BSD license that can
// be found in the tests/LICENSE file.

import expect show *
import observable-state.service show ObservableState
import .shared

main:
  test-early-changes
  test-remove

with-observed state/ObservableState [block]:
  provider := TestServiceProvider { "state": state }
  provider.install
  client := TestClient
  client.open
  try:
    block.call client
  finally:
    client.close
    provider.uninstall --wait

/**
Tests that no change is lost if it arrives while the client is still waiting
  for the initial state.
*/
test-early-changes:
  state := ObservableState
  with-observed state: | client/TestClient |
    is-done := false
    task::
      i := 0
      while not is-done:
        state["key-$(i++)"] = i
        yield
    observed := client.get-state "state"
    is-done = true
    sleep --ms=50
    state.do: | key value | expect-equals value (observed.get key)
    expect-equals state.size observed.size

/** Tests that removed keys are also removed from the state of the client. */
test-remove:
  state := ObservableState
  state["fisk"] = "hest"
  with-observed state: | client/TestClient |
    observed := client.get-state "state"
    state.remove "fisk"
    sleep --ms=50
    expect-list-equals [["fisk", "hest", null]] observed.changes
    expect-equals 0 observed.size
    expect-equals "absent" (observed.get "fisk" --if-absent=: "absent")
