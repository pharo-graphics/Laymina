"
I answer the layouts that fit a level, ranked: I measure its `LmGraphProfile` once, ask each `LmLayoutSelector` for its proposals, and sort them by score (`proposalsFor:`, `bestProposalFor:`). I am the knowledge of `LmAutomaticLayout` made explicit: my best proposal is its choice, and the others, with their scores and reasons, are the second choices it could not tell.

## Examples

```
LmLayoutAdvisor exampleCollectionHierarchy
```

## Design Rationale

- **Selectors found as subclasses.** `initialize` makes one of each subclass of `LmLayoutSelector`, sorted by name, so that a new layout is proposed as soon as its selector is loaded; `selectors:` replaces them, to restrict or extend the choice.
- **A stable ranking.** Proposals of equal score keep the order of the selectors, so that the same graph gets the same ranking every time.
- **One profile for all selectors.** The walks over the graph (components, cycles, layers) are done once, whatever the number of selectors.

## Usage

1. Code that needs to choose a layout creates me (`LmLayoutAdvisor new`) and sends `proposalsFor:` or `bestProposalFor:` with a level; `proposalsForProfile:` takes a profile already measured.
2. I keep no state about the graphs I advise on; one instance serves any number of levels.

## Invariants and Assumptions

- With the default selectors, every level gets one proposal at least (`LmGridLayoutSelector` always proposes), so `bestProposalFor:` always answers.
"
Class {
	#name : 'LmLayoutAdvisor',
	#superclass : 'Object',
	#instVars : [
		'selectors'
	],
	#category : 'Laymina-Advisor',
	#package : 'Laymina',
	#tag : 'Advisor'
}

{ #category : 'examples' }
LmLayoutAdvisor class >> exampleCollectionHierarchy [
	"Inspect the ranked proposals for a small class hierarchy, with their scores and reasons."

	<example>
	^ (self instanceDefault proposalsFor: LmLevel instanceCollectionHierarchy) inspect
]

{ #category : 'instances' }
LmLayoutAdvisor class >> instanceDefault [
	"An advisor asking every layout selector."

	<sampleInstance>
	^ self new
]

{ #category : 'advising' }
LmLayoutAdvisor >> bestProposalFor: aLevel [
	"Answer the proposal with the best score for aLevel."

	^ (self proposalsFor: aLevel) first
]

{ #category : 'initialization' }
LmLayoutAdvisor >> initialize [

	super initialize.
	selectors := (LmLayoutSelector allSubclasses sorted: [ :a :b | a name <= b name ]) collect: [ :each | each new ]
]

{ #category : 'advising' }
LmLayoutAdvisor >> proposalsFor: aLevel [
	"Answer the proposals of my selectors for aLevel, best score first."

	^ self proposalsForProfile: (LmGraphProfile on: aLevel)
]

{ #category : 'advising' }
LmLayoutAdvisor >> proposalsForProfile: aProfile [
	"Answer the proposals of my selectors for the graph aProfile describes, best score first; equal scores keep the order of my selectors."

	^ (selectors flatCollect: [ :each | each proposalsFor: aProfile ] as: Array) sorted: [ :a :b | a score >= b score ]
]

{ #category : 'accessing' }
LmLayoutAdvisor >> selectors [

	^ selectors
]

{ #category : 'accessing' }
LmLayoutAdvisor >> selectors: aCollection [

	selectors := aCollection
]
