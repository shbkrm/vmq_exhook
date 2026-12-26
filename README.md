# vmq_exhook

A plugin which calls a gRPC service, the *provider*, for authentication,
authorization, and to notify it of events.

The provider implements the service `emqx.exhook.v2.HookProvider`, defined in
[`exhook.proto`](priv/protos/exhook.proto). This is the protocol of EMQX's
ExHook, taken unchanged from the Apache 2.0 licensed EMQX 5.8.9, see
[`NOTICE`](priv/protos/NOTICE). Existing providers can be used with VerneMQ, and
there are examples for many languages.

EMQX is a trademark of EMQ Technologies. This plugin is neither affiliated with
nor endorsed by them.

## Installation

It needs VerneMQ 2.1 or later. Do this on all nodes of the cluster:

1. Unpack `vmq_exhook-VERSION.tar.gz` from the releases, e.g. to `/opt/vmq_exhook`.
   The user which runs VerneMQ has to be able to read it.
2. Copy `priv/vmq_exhook.schema` to `/usr/share/vernemq/schema`, or `share/schema`
   if you built VerneMQ yourself. Otherwise it doesn't know the settings below.
3. Add the plugin to `vernemq.conf`, and restart the node.

```
plugins.vmq_exhook = on
plugins.vmq_exhook.path = /opt/vmq_exhook
vmq_exhook.endpoint = http://127.0.0.1:9000

## If the provider decides on everything, disable the other auth plugins
plugins.vmq_passwd = off
plugins.vmq_acl = off
```

## Settings

| Setting | Default | |
|---|---|---|
| `vmq_exhook.endpoint` | `http://127.0.0.1:9000` | Use `https://` for TLS |
| `vmq_exhook.failed_action` | `deny` | `deny` or `ignore` (leave it to other plugins) if a decision can't be obtained |
| `vmq_exhook.request_timeout` | `5000` | In milliseconds |
| `vmq_exhook.authz_cache_ttl` | `0` | Seconds for which a session remembers authorization results. `0` disables the cache |
| `vmq_exhook.authz_cache_size` | `32` | Results remembered per session |
| `vmq_exhook.pool_size` | `8` | HTTP/2 connections per VerneMQ node |
| `vmq_exhook.max_pending_requests` | `5000` | Per connection. Further calls fail immediately |
| `vmq_exhook.cafile`, `certfile`, `keyfile`, `keyfile_password`, `verify_peer` | | TLS |

Without the cache, every publish is a call to the provider. With it, a revoked
permission remains in effect until the entry expires or the client reconnects.

## Hooks

The provider returns the hooks it's interested in from `OnProviderLoaded`. It is
called again after the connection to the provider was lost, so the hooks can be
changed by restarting it.

| Provider hook | VerneMQ hook | |
|---|---|---|
| `client.authenticate` | `auth_on_register` | waits |
| `client.authorize` | `auth_on_publish`, `auth_on_subscribe` | waits |
| `message.publish` | `auth_on_publish` | waits |
| `client.connect` | `auth_on_register` | |
| `client.connected` | `on_register` | |
| `client.disconnected` | `on_client_offline`, `on_client_gone` | |
| `client.subscribe` | `auth_on_subscribe` | |
| `client.unsubscribe` | `on_unsubscribe` | |
| `session.subscribed` | `on_subscribe` | |
| `session.unsubscribed` | `on_topic_unsubscribed` | |
| `session.terminated` | `on_client_gone`, `on_session_expired` | |
| `message.delivered` | `on_deliver` | |
| `message.dropped` | `on_message_drop` | |

The session waits for the hooks which decide something. The others are
notifications: they are sent in the background, may arrive in any order, and are
dropped if the provider can't keep up.

`client.connack`, `session.created`, `session.resumed`, `session.discarded`,
`session.takenover` and `message.acked` are not supported. A warning is logged if
the provider asks for them.

### Differences to EMQX

- If the provider responds with `IGNORE`, the next plugin decides. If there is
  none, VerneMQ rejects the operation. Accordingly, `result` is always `false` in
  the requests.
- With `failed_action = deny`, a message is also rejected if the call to
  `message.publish` fails.
- `message.publish` doesn't grant permission to publish by itself. Either
  `client.authorize` has to allow it, or the returned message must have the header
  `allow_publish` set to `"true"`.
- `keepalive`, `cn` and `dn` are not available. `proto_ver` is `4` for MQTT 3.1 as
  well. `sockport` is only set if the listener passes on its address.
- The publisher (`from`) isn't known in `message.delivered` and
  `message.dropped`, and the `id` of a message differs between hooks.
- Protobuf strings have to be valid UTF-8. A client with a password which isn't
  is treated as if the call had failed.

## Metrics

`exhook_connections`, `exhook_connects`, `exhook_connect_errors`,
`exhook_authz_cache_hits`, `exhook_authz_cache_misses`, and for every hook
`exhook_<hook>_requests` and `exhook_<hook>_errors`, e.g.
`exhook_client_authenticate_errors`.

## Development

    rebar3 compile
    rebar3 fmt
    scripts/test.sh PATH_TO_VERNEMQ   # a checkout of its sources
    scripts/package.sh

- `src/vmq_exhook_pb.erl` is generated from the `.proto` file at compile time.
- `src/h2` is the client side of [erlang_h2](https://github.com/benoitc/erlang_h2),
  see `src/h2/NOTICE`. VerneMQ comes with a version of it as well, which depends on
  the release, so the plugin has its own copy with different module names.

## Licence

Apache License 2.0
