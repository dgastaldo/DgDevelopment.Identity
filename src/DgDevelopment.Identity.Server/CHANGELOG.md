# Changelog

## [0.3.2](https://github.com/dgastaldo/DgDevelopment.Identity/compare/server-v0.3.1...server-v0.3.2) (2026-12-12)


### Bug Fixes

* pin Microsoft.Bcl.Cryptography in Server too ([#225](https://github.com/dgastaldo/DgDevelopment.Identity/issues/225)) ([23f60c3](https://github.com/dgastaldo/DgDevelopment.Identity/commit/23f60c31c824ecb304d8ba1c20669eb0cd64f36d))

## [0.3.1](https://github.com/dgastaldo/DgDevelopment.Identity/compare/server-v0.3.0...server-v0.3.1) (2026-12-05)


### Bug Fixes

* resolve cross-spawn and ws Dependabot alerts via npm overrides ([#201](https://github.com/dgastaldo/DgDevelopment.Identity/issues/201)) ([a001609](https://github.com/dgastaldo/DgDevelopment.Identity/commit/a001609b05549cd14af403ca56a7e907534f74b6))

## [0.3.0](https://github.com/dgastaldo/DgDevelopment.Identity/compare/server-v0.2.1...server-v0.3.0) (2026-11-21)


### Features

* add Terraform-managed Azure infrastructure for docs/integration/production ([#182](https://github.com/dgastaldo/DgDevelopment.Identity/issues/182)) ([671361d](https://github.com/dgastaldo/DgDevelopment.Identity/commit/671361de2e1f69802c8d98a2d5b05d44fde696d1))


### Bug Fixes

* resolve SonarCloud code smells (complexity, test sleep, hardcoded delimiter) ([#187](https://github.com/dgastaldo/DgDevelopment.Identity/issues/187)) ([ca55377](https://github.com/dgastaldo/DgDevelopment.Identity/commit/ca553776a01dba1b137705dbe620204e1bb8cfd2))

## [0.2.1](https://github.com/dgastaldo/DgDevelopment.Identity/compare/server-v0.2.0...server-v0.2.1) (2026-10-17)


### Bug Fixes

* resolve another ~15 SonarCloud code smells ([79cf1a0](https://github.com/dgastaldo/DgDevelopment.Identity/commit/79cf1a05c767b12182eb034aae40c42d7bab28f9))
* resolve SessionEventClient bug and ~30 SonarCloud code smells ([6094735](https://github.com/dgastaldo/DgDevelopment.Identity/commit/609473574e3b23c95199a537f1d7ba8db5f82cb0))
* resolve SonarCloud reliability bugs and minor vulnerabilities ([055a2c5](https://github.com/dgastaldo/DgDevelopment.Identity/commit/055a2c5cc77ae69f1f683025ad1ca8b5b705fe3b))

## [0.2.0](https://github.com/dgastaldo/DgDevelopment.Identity/compare/server-v0.1.0...server-v0.2.0) (2026-09-26)


### Features

* add admin authorization foundation ([b13f280](https://github.com/dgastaldo/DgDevelopment.Identity/commit/b13f280d91f8f95abacf503dc40dbea573f29d95))
* add Argon2id password hashing, authentication service, real DB user lookup ([af4ded3](https://github.com/dgastaldo/DgDevelopment.Identity/commit/af4ded37d04e42c25dc1c98c6954f5cf87639981))
* add Clients/Platforms/Audit admin UI and user role/permission/group assignment ([66ce487](https://github.com/dgastaldo/DgDevelopment.Identity/commit/66ce48707c30262d3f4667cf9008400cf8264af1))
* add device authorization endpoint, verification UI and RFC 8628 errors ([5bc3d3b](https://github.com/dgastaldo/DgDevelopment.Identity/commit/5bc3d3b51fd66d600beeeb7be4154122f2091396))
* add end-to-end integration tests for the IDP over a real HTTP/OIDC flow ([0b167fd](https://github.com/dgastaldo/DgDevelopment.Identity/commit/0b167fd84608089b7030fd98192f686a62eb284f))
* add identity platform dashboard and user pages ([338fe60](https://github.com/dgastaldo/DgDevelopment.Identity/commit/338fe60e11f733e788637b2123d2eec7e6788fb4))
* add landing page with links to OpenAPI, Scalar, and Swagger docs ([cf9240e](https://github.com/dgastaldo/DgDevelopment.Identity/commit/cf9240efc7923b3d431aecf700d8991158a17829))
* add MAUI client with OIDC/PKCE auth and self-service MFA ([a91109b](https://github.com/dgastaldo/DgDevelopment.Identity/commit/a91109b58a7c1def86287c11a58f38691dd3bcdc))
* add multi-tenant foundation (Tenant, TenantMembership, tenant-aware auth/OAuth/Users API) ([8fd8721](https://github.com/dgastaldo/DgDevelopment.Identity/commit/8fd872183ac88341c19a677d18e1d3b91278dad9))
* add OIDC user consent screen with admin-approved scopes ([637d082](https://github.com/dgastaldo/DgDevelopment.Identity/commit/637d082221a97cf9b04802e34aef2fbc11c665e0))
* add roles, permissions, and groups administration API ([c8034a5](https://github.com/dgastaldo/DgDevelopment.Identity/commit/c8034a5e6690e81f69fdad521027bcbbaa0bfb01))
* add seeding with IsSystemAccount, 30 permissions, SuperAdmin, SuperAdmins group ([e29ce81](https://github.com/dgastaldo/DgDevelopment.Identity/commit/e29ce819e7a72cb670c4c83adf7d28ad6c09e5b8))
* add Swagger/OpenAPI documentation to Server ([48256bb](https://github.com/dgastaldo/DgDevelopment.Identity/commit/48256bb0701aabdcf1d26db6cddfd98ea14affc0))
* add Swagger/OpenAPI documentation to Server ([f59b1e6](https://github.com/dgastaldo/DgDevelopment.Identity/commit/f59b1e632371bb66576cec3b23a07707e135f26a))
* add tenant switcher UI to IdentityPlatform dashboard ([fbce43c](https://github.com/dgastaldo/DgDevelopment.Identity/commit/fbce43cf77f3d20becb0dcea5689c0470702bfac))
* add tenant-aware audit log API, wire up permission claims, fix introspection ([06cb443](https://github.com/dgastaldo/DgDevelopment.Identity/commit/06cb443bd6fae70e96c530ff89a67c2aaafb9bd3))
* add tenant-aware Clients and Platforms administration API ([d617ea9](https://github.com/dgastaldo/DgDevelopment.Identity/commit/d617ea9e30d7c6cc016c66c358033cc2bbdeac97))
* add Tenants admin UI, fix cross-tenant privilege escalation ([25eb8ec](https://github.com/dgastaldo/DgDevelopment.Identity/commit/25eb8ec851372ce19a86b1ed18020a5f00d8c7e3))
* add Tenants admin UI, fix cross-tenant privilege escalation on TenantsController ([62226c2](https://github.com/dgastaldo/DgDevelopment.Identity/commit/62226c28727a0227745cad5f705af9b0fdbefd35))
* add token introspection and revocation endpoints ([a09b243](https://github.com/dgastaldo/DgDevelopment.Identity/commit/a09b2433c273a79a6fb7fc11d9d0132fab5b50f4))
* add token introspection and revocation endpoints ([a7419d6](https://github.com/dgastaldo/DgDevelopment.Identity/commit/a7419d6c2ad7ad11b646a6d2bbc2c276d86a3714))
* add TOTP and push MFA with login step and backup codes ([026c62f](https://github.com/dgastaldo/DgDevelopment.Identity/commit/026c62f7b5734731cc9526dd1779fb948b58f987))
* add users administration API ([0908b77](https://github.com/dgastaldo/DgDevelopment.Identity/commit/0908b7780af57fd268d2e8d00b895660fabfe2d9))
* auto-drop and recreate DB in development each run ([4d8f1a2](https://github.com/dgastaldo/DgDevelopment.Identity/commit/4d8f1a23096b40514c014aab4d7d4492e9aa691d))
* client ID cache with PeriodicTimer, Redis in Aspire, fix CA5404 issuer/audience validation ([4902944](https://github.com/dgastaldo/DgDevelopment.Identity/commit/490294424d3e289a30f3a14acecd71c9119df04b))
* common-password blocklist, password expiration, and mandatory admin MFA ([0a7c050](https://github.com/dgastaldo/DgDevelopment.Identity/commit/0a7c050f881965022cd40b1e01a3e52bf4ba79e1))
* complete OAuth endpoints, integrate AdminUi with login flow ([b707a3b](https://github.com/dgastaldo/DgDevelopment.Identity/commit/b707a3b86934982cd06237ec130461b9eecb4f1c))
* device authorization flow (RFC 8628) ([9cdd6bb](https://github.com/dgastaldo/DgDevelopment.Identity/commit/9cdd6bb92179313b2a6fa4c6cc8689d8ec574659))
* implement OAuth Server integration with controllers, pages, and migrations ([9297722](https://github.com/dgastaldo/DgDevelopment.Identity/commit/9297722f85da24c078aad81cae74077388cfa482))
* move personal deploy to pull-based Watchtower, migrate CI off self-hosted runner ([9f6bf31](https://github.com/dgastaldo/DgDevelopment.Identity/commit/9f6bf31e40a1cbb5feed10df509cade1a08bd65c))
* multi-tenant foundation (Tenant model, tenant-aware auth/OAuth/Users API) ([9b67a49](https://github.com/dgastaldo/DgDevelopment.Identity/commit/9b67a4984a098e7da6dd6490422678469b972601))
* number workflows by execution order, version Server + IdentityPlatform ([2574062](https://github.com/dgastaldo/DgDevelopment.Identity/commit/257406280a019ac79f826991fbef640eb214bd24))
* OIDC user consent screen with admin-approved scopes ([60a3590](https://github.com/dgastaldo/DgDevelopment.Identity/commit/60a3590c8ad6a66fb8e4a83c4477ad0cf8451f06))
* password complexity and reuse-history enforcement ([c04690e](https://github.com/dgastaldo/DgDevelopment.Identity/commit/c04690e62605f43a58643ced239e41a9cf88543b))
* platform-scope Roles/Permissions and add tenant provisioning service ([55d80ac](https://github.com/dgastaldo/DgDevelopment.Identity/commit/55d80ac8802d114e547886a03c1b9ebf293b4b8b))
* platform-scope Roles/Permissions and add tenant provisioning service ([06ef707](https://github.com/dgastaldo/DgDevelopment.Identity/commit/06ef707662b3abb17eb83d64a0769927a4ff76c8))
* rate limiting and a nonce-based CSP for the Identity server ([b8a8359](https://github.com/dgastaldo/DgDevelopment.Identity/commit/b8a83595f12b27ead39797fe593fe7b68cf14060))
* rename admin UI and use GUID client IDs ([f35038c](https://github.com/dgastaldo/DgDevelopment.Identity/commit/f35038cf06123a4aeea4a6882f03d7b24730a635))
* revoke sessions and refresh tokens on password change, with real-time push ([44db83f](https://github.com/dgastaldo/DgDevelopment.Identity/commit/44db83f74a48dc82b42b4799ba0352317bb08289))
* self-registration and password recovery ([fe3b1ae](https://github.com/dgastaldo/DgDevelopment.Identity/commit/fe3b1ae0a009d889e5f674da86a3a049b7e3e098))
* self-registration, self-service MFA, and MAUI client ([95acb0b](https://github.com/dgastaldo/DgDevelopment.Identity/commit/95acb0b78697b2c7e8503f38654252e18d808998))
* self-service MFA and profile pages ([330c665](https://github.com/dgastaldo/DgDevelopment.Identity/commit/330c6654a012cff1db13f884948e180cf6fb398f))
* self-service MFA and profile pages ([aee40a3](https://github.com/dgastaldo/DgDevelopment.Identity/commit/aee40a3d81452248bbad4ddd018bf26f82f472ad))
* session/refresh-token revocation and real-time push on password change ([67178dd](https://github.com/dgastaldo/DgDevelopment.Identity/commit/67178ddaf1cacd2a78ab1855518e4f6c97ddaeb7))
* tenant deactivate/activate + permission-catalog reconciliation ([2999b9f](https://github.com/dgastaldo/DgDevelopment.Identity/commit/2999b9f995fbb8f8dee17bec020b44c3ca82708a))
* tenant deactivate/activate + permission-catalog reconciliation ([919b60e](https://github.com/dgastaldo/DgDevelopment.Identity/commit/919b60e88ee1c06fd371301932b144c4c6ae5e69))
* TOTP and push MFA with backup codes and login step ([9a427f3](https://github.com/dgastaldo/DgDevelopment.Identity/commit/9a427f30c8db0395089e39885699f6ac97b1666e))
* wire MAUI and IdentityPlatform clients into the session-revocation push ([38998b8](https://github.com/dgastaldo/DgDevelopment.Identity/commit/38998b84f21d4036c95e73859a667c035bb23eaf))
* write superadmin and client credentials to files on first run ([8ded489](https://github.com/dgastaldo/DgDevelopment.Identity/commit/8ded489463daf44b52e0877f57bdd8c07bb2faa6))


### Bug Fixes

* add ConfigureAwait(false) to all awaits (CA2007) ([352e5ee](https://github.com/dgastaldo/DgDevelopment.Identity/commit/352e5eec678571db4bf781780d6d00137c429a2f))
* add EnableRetryOnFailure and auto-migrate in seeder ([bbd8de6](https://github.com/dgastaldo/DgDevelopment.Identity/commit/bbd8de6defbc8b9b44bf493851c990f3292cddea))
* add missing AddHealthChecks registration in Server ([a01b1fe](https://github.com/dgastaldo/DgDevelopment.Identity/commit/a01b1fe3da680896043cdee9e4039f7e9c6fc89f))
* add missing AddHealthChecks registration in Server ([9577d56](https://github.com/dgastaldo/DgDevelopment.Identity/commit/9577d5678864eba19419fbe87a440517a256014a))
* add null checks for public method parameters (CA1062) ([925d0ea](https://github.com/dgastaldo/DgDevelopment.Identity/commit/925d0ea43c33bb573d283f19f7a1a4b65d6776a5))
* address the 4 CodeQL findings on develop's baseline scan ([cea8c67](https://github.com/dgastaldo/DgDevelopment.Identity/commit/cea8c6717856e052dd9968c8236617e7fc83cc03))
* align OIDC client DTOs with IDP snake_case responses ([#23](https://github.com/dgastaldo/DgDevelopment.Identity/issues/23)) ([d502bae](https://github.com/dgastaldo/DgDevelopment.Identity/commit/d502bae8abeaa33fbdfae14e338994cc377274e9))
* align OIDC client DTOs with snake_case token and userinfo responses ([7017d59](https://github.com/dgastaldo/DgDevelopment.Identity/commit/7017d594524bdb4c1060f13d8c4e36b3bd97bdcc))
* apply migrations up-only and seed once instead of resetting the DB ([fb8e6a8](https://github.com/dgastaldo/DgDevelopment.Identity/commit/fb8e6a882d88b24b291c6e841fbcf6cfbdcc816d))
* CA1725, CA1819, CA1861, CA1305 (Guid ToString) — parameter names, array properties, static arrays ([16585e8](https://github.com/dgastaldo/DgDevelopment.Identity/commit/16585e8e229f06c6dbbb586a0e16347db2f561d5))
* close cross-tenant privilege escalation in IsGlobalAdministratorAsync ([f1a6ba0](https://github.com/dgastaldo/DgDevelopment.Identity/commit/f1a6ba0b3d35362e4bbe4d8394a8f92aa0c7f380))
* complete OIDC login round trip end-to-end ([3529c41](https://github.com/dgastaldo/DgDevelopment.Identity/commit/3529c41e956dc1a8bbf85532efe1c0fb0f47a16c))
* enable antiforgery token support for Razor Pages forms ([36af63f](https://github.com/dgastaldo/DgDevelopment.Identity/commit/36af63f6f41ea8eb64af35b8ccb1c82eaeb0b6eb))
* make Swagger always available and add startup logging ([6df7194](https://github.com/dgastaldo/DgDevelopment.Identity/commit/6df71948bd78f421d7300ddf1492542998a5be66))
* OAuth implementation hardening ([21a94ff](https://github.com/dgastaldo/DgDevelopment.Identity/commit/21a94ff2ecbad7d1da8e1f6d70b7e4d748cc02f4))
* preserve OAuth query params in login redirect via GetEncodedUrl ([2d31726](https://github.com/dgastaldo/DgDevelopment.Identity/commit/2d31726c019d37e1589bb48fa50162a72943f1f2))
* Razor Page handles both GET and POST for authorize, remove duplicata controller action ([1714683](https://github.com/dgastaldo/DgDevelopment.Identity/commit/171468326c36ce7dc42eedc87e56fe9a2ab90661))
* replace Swashbuckle with Microsoft.AspNetCore.OpenApi + Scalar ([cf91e9b](https://github.com/dgastaldo/DgDevelopment.Identity/commit/cf91e9b1f11ea3afa978b1d42c783069dbdc2dd8))
* seed correct redirect URIs for AdminUi (7018/5133) ([a2ecfeb](https://github.com/dgastaldo/DgDevelopment.Identity/commit/a2ecfeb277c4fc19ce73b2298a5e5a0ecd6a49ff))
* sign out and show login when session user no longer exists ([ccae5b0](https://github.com/dgastaldo/DgDevelopment.Identity/commit/ccae5b0111d36085cd76972c5f11dea52da27beb))
* split authorize into Razor Page (GET) + controller (POST) for proper login flow ([e408e00](https://github.com/dgastaldo/DgDevelopment.Identity/commit/e408e00922008bf02eeebd1165341b641e5864b1))
* stop AddMultiTenancy from seeding a random-GUID tenant on fresh databases ([b3a854b](https://github.com/dgastaldo/DgDevelopment.Identity/commit/b3a854b2135f3356a98f40cd996d79e47840a0b0))
* three pre-existing bugs blocking cross-origin auth, found while ([2afc067](https://github.com/dgastaldo/DgDevelopment.Identity/commit/2afc067c7a132e7fb8af539d1d65f2ca6c1c944c))
* use GetEncodedUrl for returnUrl to preserve OAuth query parameters ([6251210](https://github.com/dgastaldo/DgDevelopment.Identity/commit/6251210a5a33149d847bc52168cdfa41abc5734c))
* use IServiceScopeFactory in ClientIdCache to resolve scoped IClientRepository from singleton ([c4e318d](https://github.com/dgastaldo/DgDevelopment.Identity/commit/c4e318d20baa53bf7b14a92806ce8a81433ce4ad))
* use Microsoft.AspNetCore.OpenApi + Scalar for API docs ([266d526](https://github.com/dgastaldo/DgDevelopment.Identity/commit/266d5262925c24e7defdd3cb8a2817f38e56f318))
