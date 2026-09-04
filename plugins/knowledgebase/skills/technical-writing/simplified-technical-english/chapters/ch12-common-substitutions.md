# Chapter 12: Common Substitutions for Technical and Software Documentation

## Core Idea
A curated subset of the dictionary's non-approved words, chosen for how often they appear in software manuals, runbooks, UI text, and engineering documents, with the first approved alternative the dictionary lists. The alternative is a hint about meaning (Rule 9.1); when its part of speech differs, rebuild the sentence. This chapter is a synthesis, not the dictionary; check the full entry when the stakes are high.

## Frameworks Introduced
- **Obligation and permission**

  | Non-STE | STE alternative | Note |
  |---|---|---|
  | may | CAN | possibility and permission |
  | should, shall | MUST | requirements; in steps, use the imperative instead |
  | need (v), require (v), required, demand | NECESSARY (adj) | "It is necessary to ..." or imperative |
  | have to | imperative | "Restart the service", not "You have to restart" |
  | allow, permit, enable (v) | LET | "This option lets you ..." |
  | able, ability | CAN | "The generator can supply ..." |
  | unable | CANNOT | |
  | impossible | NOT POSSIBLE | |
  | prohibit, avoid | PREVENT | |

- **Verbs of doing and making**

  | Non-STE | STE alternative |
  |---|---|
  | perform, execute, implement, accomplish, effect (v) | DO |
  | utilize, employ, adopt | USE |
  | create, manufacture | MAKE |
  | modify, alter, amend, vary | CHANGE |
  | delete | ERASE (or TV "delete" in a computer context) |
  | terminate, halt, end (v), shut down, breakdown | STOP |
  | begin, commence, initiate, actuate, restart, resume | START |
  | finish | COMPLETE |
  | obtain, achieve, acquire, gain, reach | GET |
  | provide, allocate, assign, describe | GIVE |
  | run, function (v) | OPERATE |
  | maintain, retain, save, store | KEEP |
  | consist of, comprise, feature (v), design (v) | HAVE |
  | copy (v) | WRITE (or TV "copy" in a computer context) |
  | transfer, handle (v) | MOVE |
  | load (v) | INSTALL (or TV "load" in system operations) |
  | restore | REPAIR |
  | reduce, restrict, decrease (n) | DECREASE (v) |
  | improve | BETTER (adj) |
  | attempt | TRY |
  | consider, assume | THINK |
  | correspond, match (v) | AGREE / ALIGN |

- **Verbs of checking, seeing, telling**

  | Non-STE | STE alternative |
  |---|---|
  | ensure, verify, confirm, check (v), establish, account for | MAKE SURE |
  | inspect, examination, evaluation, survey | EXAMINE |
  | observe | MONITOR |
  | detect, determine, locate, spot (v) | FIND |
  | display (v), indicate, appear, represent | SHOW |
  | inform, notify, alert, advise, state (v), request, order (v) | TELL |
  | choose | SELECT |
  | press | PUSH (or TV "press" in a computer context) |
  | click (v) | CLICK (n) in general; TV "click" in a computer context |
  | drag | PULL (or TV "drag" in a computer context) |
  | enter | GO INTO; TV "enter" for data input |
  | respond | RESULT (n); TV "respond" in navigation |
  | fail, failure | IF ... NOT ("If the pump does not operate") |
  | depend | IF |
  | affect | EFFECT (n): "have an effect on" |
  | result (v) | CAUSE |

- **Adjectives**

  | Non-STE | STE alternative |
  |---|---|
  | main, major, primarily | PRIMARY |
  | appropriate | APPLICABLE |
  | adequate | SUFFICIENT |
  | insufficient, lack | NOT SUFFICIENT |
  | additional, further | MORE |
  | several | SOME |
  | various | DIFFERENT |
  | similar | EQUIVALENT |
  | entire, whole | FULL |
  | final | LAST |
  | following | THESE |
  | significant, fundamental | IMPORTANT |
  | critical | VERY IMPORTANT |
  | vital | MANDATORY |
  | valid, successful | CORRECT |
  | acceptable, allowable | PERMITTED |
  | alternate | ALTERNATIVE |
  | certain | SURE |
  | difficult, complicated | NOT EASY |
  | big, huge, abundant, considerable | LARGE |
  | little, minor | SMALL |
  | few | SMALL NUMBER |
  | complete (adj) | COMPLETED |
  | old | REMAINING, USED, EXPIRED |
  | variable | CHANGE (v) |

- **Adverbs and connectors**

  | Non-STE | STE alternative |
  |---|---|
  | however, yet | BUT |
  | therefore | THUS, AS A RESULT |
  | since, as (causal) | BECAUSE |
  | whether | IF |
  | whilst | WHILE |
  | till | UNTIL |
  | whenever, once (conj) | WHEN |
  | otherwise | IF ... NOT |
  | via | THROUGH |
  | within | IN |
  | throughout | DURING |
  | due to, by means of | BECAUSE OF, WITH |
  | instead, alternatively | ALTERNATIVE (n) |
  | often | FREQUENTLY |
  | normally, generally | USUALLY |
  | nearly | ALMOST |
  | exactly, precisely | ACCURATELY |
  | properly, securely | CORRECTLY |
  | completely, entirely, thoroughly, absolutely | FULLY |
  | partially, partly | NOT FULLY |
  | already | IN PROGRESS, or often no alternative |
  | just | ONLY (not IMMEDIATELY, see Rule 9.1) |
  | now | AT THIS TIME |
  | later | SUBSEQUENTLY |
  | next (adv) | THEN |
  | twice, once (adv) | TWO TIMES, ONE TIME |
  | repeatedly | AGAIN AND AGAIN |
  | never | DO NOT |
  | still | STAY (v) |
  | simultaneously | AT THE SAME TIME |

- **Nouns**

  | Non-STE | STE alternative |
  |---|---|
  | amount | QUANTITY |
  | action, stage | STEP |
  | activity, job | TASK, WORK |
  | capability | FUNCTION |
  | case, situation, state (n) | CONDITION |
  | characteristic | PROPERTY |
  | option | ALTERNATIVE |
  | order (n) | SEQUENCE |
  | origin | SOURCE |
  | process (n) | PROCEDURE |
  | technique, way | METHOD, PROCEDURE |
  | portion | PART, PIECE |
  | place | POSITION |
  | kind | TYPE |
  | reason, factor | CAUSE |
  | delay (n) | INTERVAL |
  | setting | ADJUSTMENT |
  | size | DIMENSION |
  | glitch | ERROR |
  | flaw | DAMAGE |
  | gap | CLEARANCE |
  | limitation | LIMIT |
  | review (n) | INSPECTION |
  | completion, conclusion | END |
  | absence | NONE |
  | people | PERSON, PERSONNEL |
  | both | THE TWO |
  | either | ONE OF THE TWO, OR |
  | neither | TWO ... NOT |
  | every | ALL |
  | another | ONE MORE |

- **Software vocabulary is mostly technical terms, not dictionary words**: Category 19 technical nouns cover backup, chatbot, cursor, database, e-mail, field, file, firewall, icon, interface, laptop, large language model, menu, metadata, network, operating system, plug-in, screen, token, toolbar, touchscreen, update, XML. Category 2 technical verbs cover click, enter, press, type, tap, swipe, copy, cut, paste, save, delete, filter, sort, scroll, navigate, enable, disable, encrypt, validate, abort, boot, debug, download, upload, install, load, reboot, update, upgrade. "Click Save" is a technical verb plus quoted text. Prefer the approved verb when it carries the meaning ("Put the file in the folder" over "Move" only if "put" fits); otherwise the technical verb is legal.

## Key Concepts
- **First-listed alternative**: The dictionary's leading suggestion; usually the same part of speech.
- **Context-gated technical verb**: A lowercase verb that is legal only inside its category's context ("enter", "press", "click", "load", "respond").
- **Construction alternative**: An entry whose alternative is a pattern ("IF ... NOT", "DO ... AGAIN") rather than a word.

## Mental Models
- Modal verbs collapse to CAN, MUST, WILL. Everything else is an imperative or "it is necessary".
- Ten approved verbs cover most software prose: DO, USE, MAKE, CHANGE, START, STOP, GET, GIVE, KEEP, SHOW, plus MAKE SURE and TELL.
- If a software word is a noun in your product glossary, it is a technical noun; if it is a UI action, it is probably a category 2 technical verb.

## Anti-patterns
- **Swapping without checking the part of speech**: "need" → "necessary" requires "It is necessary to".
- **Using "just", "already", "otherwise" literally** through their alternatives.
- **Replacing legitimate technical verbs** ("delete", "click") with awkward dictionary constructions in a computer context.

## Key Takeaways
1. Requirements: MUST or the imperative; possibility: CAN; permission: LET.
2. Doing verbs collapse to DO, USE, MAKE, CHANGE, START, STOP, GET, GIVE, KEEP, OPERATE.
3. Checking collapses to MAKE SURE, EXAMINE, MONITOR, FIND; reporting to SHOW and TELL.
4. Connectors: BUT, THUS, AS A RESULT, BECAUSE, IF, WHEN, THEN, WHILE, UNTIL.
5. Software nouns and UI actions are technical terms under categories 19 and 2; use them, in their own part of speech.

## Connects To
- **Ch 2**: Rules 1.5, 1.6, and 1.12 for the technical-term escape hatch.
- **Ch 10**: Rule 9.1 when the swap changes meaning or grammar.
- **Ch 11**: The recurring-errors list this chapter extends.
