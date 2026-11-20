# editor-llm Specification

## Purpose

States where the editors' AI features may send buffer contents, when they send
anything at all, and where the credential they present comes from, so that
editing a file never puts its contents on a third-party service.

## Requirements

### Requirement: Editor AI reaches only the operator's server

Every AI feature in Doom Emacs and Neovim -- inline completion and chat -- SHALL
send requests only to the one address the configuration declares, a loopback
port forwarded to the operator's own model server. No editor AI feature SHALL
have any other backend or fallback, except a chat request to another host that
the operator makes or approves.

The boundary stops at that address: the forward and server behind it run
outside this repository, so what happens beyond it is accepted as out of scope.

#### Scenario: The server is down

- **WHEN** the forward or the server is down and the operator requests a
  completion or sends a chat message
- **THEN** the request fails, and nothing is sent to any other host

#### Scenario: An approved tool call

- **WHEN** the operator approves a chat tool call that reaches another host, as
  *Chat sends only what the operator gives it* allows
- **THEN** that one call goes to that host, and nothing else does

#### Scenario: No cloud backend is selectable

- **WHEN** the operator lists the backends or adapters a chat feature offers
- **THEN** the operator's server is the only one

### Requirement: The server is declared once

The server's address and model name SHALL each be declared once for the
editors, and every editor SHALL read them from that declaration. Changing
either SHALL need one edit and no change to any editor configuration.

#### Scenario: The model changes

- **WHEN** the operator changes the declared model name and logs in again
- **THEN** completion and chat in both editors use the new model, and no editor
  configuration was edited

### Requirement: Completion is off until turned on

Inline completion SHALL be off whenever an editor starts, and SHALL send no
request while it is off. One operator action SHALL turn on automatic suggestions
for the rest of that editor session.

#### Scenario: A fresh session sends nothing

- **WHEN** an editor starts and the operator types in any buffer without
  turning completion on
- **THEN** no completion request is made

#### Scenario: Turned on once for the session

- **WHEN** the operator turns completion on and then opens and edits other
  buffers
- **THEN** suggestions appear automatically in each of them until the session
  ends or the operator turns completion off

### Requirement: Chat sends only what the operator gives it

A chat feature SHALL send only the content the operator explicitly includes in
a request. It SHALL offer the model no tool unless the operator adds that tool
to the chat. A tool that reaches any host but the operator's server SHALL run
only after the operator approves that call.

#### Scenario: The model asks for a file

- **WHEN** a model's reply asks to read a file in a chat the operator has added
  no tool to
- **THEN** the file is not read, because no tool exists to read it

#### Scenario: The model asks to fetch a web page

- **WHEN** the operator has added the web-fetching tool to a chat and the model
  asks it to fetch a page
- **THEN** nothing is fetched until the operator approves that request

### Requirement: The credential never enters the repository or the store

The server's API key SHALL be read at runtime from a file outside both this
repository and the Nix store. The configuration SHALL name only that file's
path, never the key.

#### Scenario: Searching the configuration for the key

- **WHEN** the system is built and its closure and this repository are searched
  for the key's value
- **THEN** it is found in neither

#### Scenario: The key file is missing

- **WHEN** the key file does not exist and the operator requests a completion or
  sends a chat message
- **THEN** the request fails visibly, and the editor stays usable
