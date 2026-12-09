# Tamarin models: authentication in NTN-to-TN integration (3GPP Store-and-Forward)

Artifact for the paper *SoK: Authentication in Non-Terrestrial to Terrestrial
Network Integration: Systematising and Formally Verifying 3GPP
Store-and-Forward Security* (revised version).

Eleven Tamarin theories, 106 lemmas. Every lemma is proved or refuted
automatically; the whole set runs in under a minute.

| | theories | lemmas | verified | falsified |
|---|---|---|---|---|
| Scenario models (A to E) | 5 | 51 | 36 | 15 |
| Supplementary models | 6 | 55 | 42 | 13 |
| Total | 11 | 106 | 78 | 28 |

"Falsified" means Tamarin found an attack trace. For `exists-trace` lemmas,
"verified" means that the trace exists.

## 1. Reproducing the results

Requirements: `tamarin-prover` 1.10.0 and `maude` (tested with Maude 3.2) on
the `PATH`.

```
./run_all.sh                       # all eleven theories
./run_all.sh C_split_mme.spthy     # only the theories given
```

`run_all.sh` proves each theory, writes the Tamarin summary of each to
`results/<theory>.txt`, collects one line per lemma in `results/SUMMARY.txt`
(`<theory> <lemma> verified|falsified`), and, when run without arguments,
compares that file with `expected_results.txt`. It prints
`all results match expected_results.txt` on success and writes
`results/DIFF.txt` otherwise. The `results/` directory shipped here is the
output of our own run.

A single theory can also be checked directly, or explored interactively:

```
tamarin-prover --prove C_split_mme.spthy
tamarin-prover interactive .
```

If Tamarin reports a locale error, set `LANG=C.UTF-8` (the script does this).

## 2. What the models are, and what they are not

The models are **architecture-level**. Each abstracts the AKA exchange to its
interface (a challenge that authenticates the network, a response that
authenticates the UE, a session anchor derived from the long-term key and the
challenge) and is detailed where the five scenarios differ: which entity holds
which key, what enters each key derivation, over which link key material
travels, at which event each side regards a run as complete, and what a
captured satellite yields.

They are **not** full protocol verifications of EPS-AKA or 5G-AKA. The
terrestrial AKA core has been verified at protocol level elsewhere (5G-AKA
with sequence numbers, XOR and resynchronisation; the key-establishment stack
down to access-stratum keys and handovers). The models take that core as a
sound black box and analyse what satellite integration changes around it.

A verified lemma therefore means: no attack within the architecture-level
model, that is, none that exploits key placement, derivation inputs, message
routing, the order of commitments, or capture. It does not exclude attacks
below the abstraction.

## 3. Assumptions shared by the scenario models

| Assumption | In the scenario models | Lifted in |
|---|---|---|
| Network attacker | Dolev-Yao on the service link and on the feeder link where it carries relayed UE traffic. This subsumes a delaying, buffering S&F relay. | |
| Feeder link, operator provisioning (ground to satellite) | Confidential and authentic, not reliable: the attacker may delay or drop, not read or forge (the TR's NDS/IP assumption). | `C_split_mme_feeder` |
| Satellite capture | `Reveal_*` rules leak what each scenario stations on board: nothing (A), the token key `k_v` (B), the delivered AV and `KASME*` (C, the whole on-board state), the `K_nsat` store (D), the `K` store (E). Because the attacker controls the links, read-out of a satellite's secrets subsumes an actively malicious satellite. | `D_onboard_iops_fullstate`, `E_onboard_fullk_fullstate` |
| Subscribers | All enrolled subscribers are honest; the attacker can act as an unenrolled UE and replay or rewrite messages. | `B_token_insider` |
| Cryptography | Symbolic and perfect. `AUTN = mac(K, RAND)`, response `f2`, anchors by `kdf`. | |
| Freshness | USIM SQN check as a restriction: each challenge is accepted once per UE. Removing the restriction re-enables the classic AKA replay. | |
| Vocabulary | EPS (KASME, MME, HSS). The 5GS counterparts have the same shape at this level of abstraction. | |

## 4. Scenario models (Table 2 of the paper)

| Theory | Scenario | Lemmas |
|---|---|---|
| `A_ground_aka.spthy` | A: satellite relays, AKA terminates on the ground | 7 |
| `B_token_assisted.spthy` | B: token-gated storage on board, AKA on the ground | 14 |
| `C_split_mme.spthy` | C: split MME, satellite-bound `KASME*` on board | 12 |
| `D_onboard_iops.spthy` | D: on-board core with derived keys `K_nsat = KDF(MK, nsat)` | 9 |
| `E_onboard_fullk.spthy` | E: on-board core with the permanent key `K` | 9 |

Mapping from the rows of Table 2 to lemmas:

| Row of Table 2 | A | B | C | D | E |
|---|---|---|---|---|---|
| protocol completes | `sanity_full_run` | `sanity_static`, `sanity_counter`, `sanity_bound`, `sanity_ground_aka` | `sanity_full_run` | `sanity_full_run` | `sanity_full_run` |
| session-key secrecy, no capture | `secrecy_kasme`, `secrecy_kasme_ue` | `aka_secrecy_under_tok_reveal`, `aka_secrecy_ue_under_tok_reveal` | `secrecy_nas_keys` | `session_key_secrecy` | `session_key_secrecy_no_compromise` |
| injective agreement UE to network | `agreement_ue_to_net` | `ground_agreement_ue_to_net` | `agreement_ue_to_nt` | `agreement_ue_to_net` | `agreement_ue_to_net` |
| injective agreement network to UE | `agreement_net_to_ue` | `ground_agreement_net_to_ue` | `agreement_nt_to_ue` | `agreement_net_to_ue` | `agreement_net_to_ue` |
| storage authorisation: static / one-time / bound one-time | | `storage_auth_static` (falsified), `storage_auth_counter` (falsified), `storage_auth_bound` and `inj_storage_auth_bound` (verified) | | | |
| permanent-identifier secrecy | `imsi_confidentiality` (falsified) | same | same | same | same |
| reject authenticity | `reject_authenticity` (falsified) | inherited from A, not mechanised | inherited | inherited | inherited |
| RES-time context agreed (before NAS SMC) | `agreement_ue_to_net` (the commit is at RES) | `ground_agreement_ue_to_net` (same) | `early_commit_agreement` (falsified) | `res_time_agreement` | `res_time_agreement` |
| long-term keys safe under capture | vacuous | `aka_secrecy_under_tok_reveal` | `kasme_isolation` | `mk_never_known` | `ltk_secrecy_under_compromise` (falsified) |
| other satellites' sessions safe under capture | vacuous | as above | `cross_sat_isolation` | `cross_sat_secrecy_under_compromise` | `cross_sat_secrecy_under_compromise` (falsified) |
| captured satellite's sessions safe | vacuous | n/a | `sat_session_secrecy` (falsified) | `compromised_sat_sessions` (falsified) | `session_key_secrecy` (falsified) |
| storage authorisation under capture | | `storage_auth_bound_under_reveal` (falsified) | | | |

Three further lemmas of `C_split_mme` qualify the falsified
`early_commit_agreement`:

* `mismatch_never_completes` (verified): a context that mismatches the UE's is
  never confirmed by NAS Security Mode Complete.
* `early_commit_keys_secret` (verified): the mismatch discloses no key.
* `av_burn_possible` (exists-trace, verified): what the trace costs is a
  consumed authentication vector and an unusable on-board context.

## 5. Supplementary models (Table 5 of the paper)

Each changes one assumption of a scenario model.

| Theory | What it changes | Lemmas | Main results |
|---|---|---|---|
| `D_onboard_iops_fullstate.spthy`, `E_onboard_fullk_fullstate.spthy` | On-board state split into a credential store (`Reveal_Sat_Creds`) and active-session state (`Reveal_Sat_Session`, from RES verification on, so including partial contexts) | 7, 6 | Session compromise is equally contained in D and E (`session_only_contained`, `session_only_creds_safe` / `session_only_ltk_safe`). They separate only under credential compromise: contained to one satellite in D (`mk_never_known`, `creds_cross_sat_contained`, `agreement_ue_to_net_other_sat` verified; `creds_same_sat_all_sessions` falsified), global in E (`ltk_secrecy_under_creds`, `creds_cross_sat_contained`, `agreement_ue_to_net_other_sat` falsified). |
| `C_split_mme_feeder.spthy` | The MME-T to MME-NT delivery passes through a link the attacker may read (`FeederRead`), forge on (`FeederWrite`) or drop from (`FeederDrop`), per satellite | 15 | Confidentiality lost: session secrecy and agreement in both directions fail for that satellite only. Integrity lost: the network's authentication of UEs fails, the UE is never misled. Availability lost: no safety property affected, liveness is. `K` and the ground `KASME` stay secret under any combination. |
| `BC_composed.spthy` | Token gate of B in front of the split-MME flow of C | 9 | Adds admission control (`gated_admission`, `no_vector_spent_for_outsiders`), keeps C's secrecy and SMC-time agreement, does not repair the RES-time agreement (`early_commit_agreement` falsified, `av_burn_still_possible`). |
| `C_split_mme_satbind.spthy` | MME-T adds `mac(KASME, <'sat', SAT>)` to the delivery; the UE checks it before deriving `KASME*` | 12 | `early_commit_agreement` verified, `no_av_burn` verified. |
| `B_token_insider.spthy` | A malicious enrolled subscriber; satellite-wide token key versus per-subscriber key `k_u = KDF(k_v, IMSI)` | 6 | Satellite-wide key: the insider stores messages in the name of honest subscribers (`insider_forges_shared` falsified). Per-subscriber key: contained to its own identity (`insider_contained_persub` verified). |

The complete list of lemmas and outcomes is in `expected_results.txt`.

## 6. Limitations

* **Abstraction.** AKA internals are not modelled. Results are relative to
  the terrestrial protocol-level proofs.
* **SQN.** Freshness is a restriction. SQN arithmetic, acceptance windows,
  wrap-around, AUTS resynchronisation, time-based SQN (Solution #1) and the
  m-value profile (Solution #3) are not modelled.
* **Inverse AKA** (Solutions #1, #7) is not modelled.
* **Denial of service** is treated qualitatively (who can cause an event),
  not quantitatively (rates, costs, puzzles, quotas).
* **Synchronisation and proxies.** MME-NT/MME-T context synchronisation,
  context transfer between satellites, suspend/resume and the SA2
  intermediaries appear only as the Dolev-Yao network and as the corruptible
  ground-to-satellite delivery of `C_split_mme_feeder`. The return path and
  the integrity of one-off provisioning in B, D and E are not modelled.
* **Compromise.** Capture is a read-out of secrets. Partial extraction,
  time-bounded compromise, recovery, and compromise of ground entities are
  not modelled.
* **Privacy.** `imsi_confidentiality` is identifier secrecy, a reachability
  property. It is necessary, not sufficient, for unlinkability, which would
  need an equivalence-based analysis (Tamarin diff mode or ProVerif `choice`).
  No unlinkability result is claimed.

## 7. Files

```
A_ground_aka.spthy  B_token_assisted.spthy  C_split_mme.spthy
D_onboard_iops.spthy  E_onboard_fullk.spthy            scenario models
B_token_insider.spthy  C_split_mme_satbind.spthy  C_split_mme_feeder.spthy
D_onboard_iops_fullstate.spthy  E_onboard_fullk_fullstate.spthy
BC_composed.spthy                                       supplementary models
run_all.sh              proves everything and checks the outcome
expected_results.txt    expected outcome of each of the 106 lemmas
results/                Tamarin summaries of our run, and SUMMARY.txt
```
