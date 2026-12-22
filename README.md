# VoteChain Zero

![CI](https://github.com/Shreyash0895/VoteChain-Zero/actions/workflows/ci.yml/badge.svg)

A tamper-evident e-voting system. Every vote is digitally signed in the voter's browser, recorded on a custom blockchain (SHA-256, Merkle trees, Proof-of-Work), and verifiable afterwards with a private receipt, without revealing who voted for whom.

## Live Demo

| | Link |
|---|---|
| **Web app** | https://votechain-zero-1.onrender.com |
| **API** | https://votechain-zero.onrender.com |
| **API health** | https://votechain-zero.onrender.com/actuator/health |
| **API docs (Swagger)** | https://votechain-zero.onrender.com/swagger-ui.html |
| **Source code** | https://github.com/Shreyash0895/VoteChain-Zero |

> The demo runs on Render's free tier. The API sleeps after 15 minutes without traffic, so the first request can take about a minute to wake it. The free database is for demo purposes only and may be reset.

## Features

**Voting**
- Voter registration and password login (JWT, stateless)
- One vote per voter per election, enforced server-side
- Election lifecycle: Draft → Active → Closed, with automatic closing at the end time
- Candidate profiles with party images

**Blockchain integrity**
- Each election has its own chain, starting from a genesis block
- Votes are batched into blocks, hashed with SHA-256, linked to the previous block and mined with Proof-of-Work
- Merkle tree root per block, so any single vote can be proven to be inside it
- Full chain validation recomputes every hash, Merkle root and signature from scratch
- Blockchain explorer page and a built-in tamper demo for administrators

**Cryptographic proof**
- **Digital signatures:** every vote is signed with ECDSA P-256 in the browser (WebCrypto). The private key is non-extractable and never leaves the device
- **Verifiable receipts:** after voting, a voter gets a receipt and can check on the `/verify` page that the vote is in a mined block. The Merkle proof is recomputed in the browser and the signature is checked, and the response contains no candidate or voter data
- Changing a candidate directly in the database breaks the signature and is caught by chain validation

**Privacy and results**
- Voters are pseudonymous on the chain, with no link back to their account
- Live counts are visible to administrators only
- After an election closes, everyone sees the winner, margin, chart and standings

**Engineering**
- Unit tests (JUnit 5, Mockito, AssertJ) for hashing, Merkle proofs, signatures and chain validation
- GitHub Actions CI: backend tests, frontend build, Docker image build
- Production Docker images, Docker Compose stack, optional automatic HTTPS with Caddy
- Auto-deploy workflow over SSH

## Tech Stack

| Layer | Technology |
|---|---|
| Backend | Java 21, Spring Boot 3.3.2 (Web, Data JPA, Security, Validation, Actuator), JWT, Springdoc OpenAPI, Lombok |
| Database | PostgreSQL 16 |
| Frontend | React, Vite, Tailwind CSS, Recharts |
| Crypto | SHA-256, Merkle trees, Proof-of-Work, ECDSA P-256 |
| DevOps | Docker, Docker Compose, Nginx, Caddy, GitHub Actions, Render |

## How the blockchain works

1. **Genesis:** each election starts with block 0, whose previous hash is 64 zeros.
2. **Casting a vote:** the browser signs `electionId:candidateId`. The server checks the signature against the voter's registered public key, confirms the voter has not voted, and stores the vote as pending.
3. **Mining:** when enough votes are pending (default 5), they are grouped into a block. A Merkle root is computed over their transaction hashes. The block is linked to the previous hash, and the nonce is increased until the hash starts with the required number of zeros (default difficulty 4). Leftover votes are mined when the election closes.
4. **Validation:** every block is rechecked: its hash, its Merkle root, its link to the previous block, and each vote signature. Any edit to the database shows up as a failed check.
5. **Receipt verification:** the server returns the block and a Merkle proof. The browser recomputes the root itself and compares it.

## Run locally (development)

Requires Docker only.

```bash
docker-compose up -d
```

| Service | URL |
|---|---|
| Frontend (run separately, see below) | http://localhost:5173 |
| API health | http://localhost:8080/actuator/health |
| Swagger UI | http://localhost:8080/swagger-ui.html |
| pgAdmin | http://localhost:5050 |

Frontend:

```bash
cd frontend
npm install
npm run dev
```

If the backend fails to start after you have also run the production stack, reset the local database with `docker-compose down -v`, then `docker-compose up -d`.

## Run the production stack with Docker

```bash
cp .env.prod.example .env.prod      # fill in strong secrets
docker compose --env-file .env.prod -f docker-compose.prod.yml up -d --build
```

The app is then served at `http://localhost:8081`. Add `--profile https` and set `DOMAIN` to get automatic HTTPS through Caddy on a server. HTTPS is required for vote signing outside localhost, because browsers only allow WebCrypto on secure origins.

## Configuration

| Variable | Purpose |
|---|---|
| `SPRING_DATASOURCE_URL` | JDBC URL, e.g. `jdbc:postgresql://host:5432/dbname` |
| `SPRING_DATASOURCE_USERNAME` / `SPRING_DATASOURCE_PASSWORD` | Database credentials |
| `JWT_SECRET` | Secret used to sign login tokens, long and random |
| `ADMIN_EMAIL` / `ADMIN_PASSWORD` | Administrator account, created on the first start with an empty database |
| `PORT` | Port the API listens on |

Never commit `.env` or `.env.prod`.

## Deployment

**Render (free tier, used for the live demo)**
1. **Database:** a Render PostgreSQL instance in the same region as the API.
2. **API:** a Render Web Service built from the repository's root `Dockerfile`, with the variables above.
3. **Web app:** a Render Static Site with root directory `frontend`, build command `npm ci && npm run build`, publish directory `dist`, and `NODE_VERSION=22`. Two rewrite rules: `/api/*` to the API's `/api/*`, then `/*` to `/index.html`.

**Your own server (VPS)**
Use the production Docker Compose stack with the HTTPS profile, and set up the SSH secrets used by the deploy workflow (`SERVER_HOST`, `SERVER_USER`, `SERVER_SSH_KEY`).

## Testing and CI

```bash
mvn test        # backend unit tests
```

Every push runs the CI workflow: backend tests, frontend build, and a Docker image build. A successful run on `main` can trigger the deploy workflow.




## Author

**Shreyash Jokare**: [GitHub](https://github.com/Shreyash0895)