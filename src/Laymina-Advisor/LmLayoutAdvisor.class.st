"
I fill an `LmLayoutBasket` with the bids of every `LmLayoutSelector` for a level and rank them with my `LmBidRanking` (`basketFor:`, `bidsFor:`, `bestBidFor:`). I am the knowledge of `LmAutomaticLayout` made explicit: with my default ranking, by fit, my best bid is its choice, and the others, with their facts and reasons, are the second choices it could not tell.

## Examples

```
LmLayoutAdvisor exampleCollectionHierarchy
```

## Design Rationale

- **Selectors found as subclasses.** `initialize` makes one of each subclass of `LmLayoutSelector`, sorted by name, so that a new layout bids as soon as its selector is loaded; `selectors:` replaces them, to restrict or extend the choice.
- **The ranking is mine to change** (`ranking:`): `LmBidRanking byFit` by default, `byFitAndSpeed` to let a cheap layout that fits less come first.
- **One profile for all selectors.** The walks over the graph (components, cycles, layers) are done once, whatever the number of selectors.

## Usage

1. Code that needs to choose a layout creates me (`LmLayoutAdvisor new`), maybe gives me a ranking, then asks `basketFor:` to browse the bids, or `bestBidFor:`; `LmAutomaticLayout` keeps one and asks `bestBidFor:`.
2. I keep no state about the graphs I advise on; one instance serves any number of levels, a new basket for each.

## Invariants and Assumptions

- With the default selectors, every basket holds one bid at least (`LmGridLayoutSelector` always bids), so `bestBidFor:` always answers.
"
Class {
	#name : 'LmLayoutAdvisor',
	#superclass : 'Object',
	#instVars : [
		'selectors',
		'ranking'
	],
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'examples' }
LmLayoutAdvisor class >> exampleCollectionHierarchy [
	"Inspect the basket of bids for a small class hierarchy, with their fits, costs and reasons."

	<example>
	^ (self instanceDefault basketFor: LmLevel instanceCollectionHierarchy) inspect
]

{ #category : 'instances' }
LmLayoutAdvisor class >> instanceDefault [
	"An advisor asking every layout selector."

	<sampleInstance>
	^ self new
]

{ #category : 'advising' }
LmLayoutAdvisor >> basketFor: aLevel [
	"Answer a basket holding the bids of all my selectors for aLevel, ranked by my ranking."

	^ self basketForProfile: (LmGraphProfile on: aLevel)
]

{ #category : 'advising' }
LmLayoutAdvisor >> basketForProfile: aProfile [
	"Answer a basket holding the bids of all my selectors for the graph aProfile describes, ranked by my ranking."

	| basket |
	basket := LmLayoutBasket on: aProfile ranking: ranking.
	selectors do: [ :each | each bidOn: basket ].
	^ basket
]

{ #category : 'advising' }
LmLayoutAdvisor >> bestBidFor: aLevel [
	"Answer the best bid for aLevel."

	^ (self basketFor: aLevel) best
]

{ #category : 'advising' }
LmLayoutAdvisor >> bidsFor: aLevel [
	"Answer the bids for aLevel, best first."

	^ (self basketFor: aLevel) bids
]

{ #category : 'initialization' }
LmLayoutAdvisor >> initialize [

	super initialize.
	selectors := (LmLayoutSelector allSubclasses sorted: [ :a :b | a name <= b name ]) collect: [ :each | each new ].
	ranking := LmBidRanking byFit
]

{ #category : 'accessing' }
LmLayoutAdvisor >> ranking [

	^ ranking
]

{ #category : 'accessing' }
LmLayoutAdvisor >> ranking: aRanking [

	ranking := aRanking
]

{ #category : 'accessing' }
LmLayoutAdvisor >> selectors [

	^ selectors
]

{ #category : 'accessing' }
LmLayoutAdvisor >> selectors: aCollection [

	selectors := aCollection
]
