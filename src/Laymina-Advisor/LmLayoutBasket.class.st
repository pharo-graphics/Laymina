"
I am the basket passed around the layout selectors for one graph: each puts its bids in me (`add:`), then I answer them ranked by my `LmBidRanking`, and let a user look at the best one and move on to the next ones (`best`, `current`, `next`, `previous`).

## Examples

```
LmLayoutBasket instanceCollectionHierarchy.
LmLayoutAdvisor exampleCollectionHierarchy
```

## Design Rationale

- **Bidding and ranking are apart.** Selectors only say what they offer and what it costs; how bids compare is the ranking's, so that one basket of bids serves users who want different things.
- **Browsing in the basket.** A user who does not like the best bid takes the next one: I keep the position, and adding a bid brings it back to the best.
- **A stable ranking.** Bids of equal value keep the order they were added in, the order of the selectors, so that the same graph gets the same ranking every time.
- **I hold the profile**, so that selectors read the facts of the graph from me and every one of them reads the same.

## Usage

1. `LmLayoutAdvisor>>basketForProfile:` creates me with `on:ranking:` and passes me to each selector (`LmLayoutSelector>>bidOn:`).
2. Code that chooses a layout reads `best`, or browses with `next` and `previous` and reads `current`; `bids` answers them all, ranked; `valueOf:` the value the ranking gives a bid.
3. I am mutable and belong to one choice on one graph; I am thrown away afterwards.

## Implementation Notes

The ranking is computed when first asked and kept until a bid is added.

## Invariants and Assumptions

- `best`, `current`, `next` and `previous` need one bid at least.

A basket may carry a goal: `targetWidth:`, the width the drawing should keep within (step 5 of the layout advisor plan); selectors that know widths bid layouts configured for it, see `LmLayeredLayoutSelector>>bidWithin:on:`.
"
Class {
	#name : 'LmLayoutBasket',
	#superclass : 'Object',
	#instVars : [
		'profile',
		'ranking',
		'bids',
		'ranked',
		'position',
		'targetWidth'
	],
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'instances' }
LmLayoutBasket class >> instanceCollectionHierarchy [
	"A basket for a small class hierarchy, ranked by fit, holding a bid of a grid."

	<sampleInstance>
	^ (self on: (LmGraphProfile on: LmLevel instanceCollectionHierarchy) ranking: LmBidRanking byFit)
		  add: LmLayoutBid instanceGrid;
		  yourself
]

{ #category : 'instance creation' }
LmLayoutBasket class >> on: aProfile ranking: aRanking [
	"Answer an empty basket for the bids on the graph of aProfile, ranked by aRanking."

	^ self new setProfile: aProfile ranking: aRanking
]

{ #category : 'bidding' }
LmLayoutBasket >> add: aBid [
	"Add aBid; browsing starts again from the best bid."

	bids add: aBid.
	ranked := nil.
	position := 1.
	^ aBid
]

{ #category : 'browsing' }
LmLayoutBasket >> best [

	^ self bids first
]

{ #category : 'accessing' }
LmLayoutBasket >> bids [
	"Answer my bids, ranked by my ranking, best first."

	^ ranked ifNil: [ ranked := ranking rank: bids ]
]

{ #category : 'browsing' }
LmLayoutBasket >> current [
	"Answer the bid being looked at: the best one, until next or previous move on."

	^ self bids at: position
]

{ #category : 'browsing' }
LmLayoutBasket >> hasNext [

	^ position < self bids size
]

{ #category : 'browsing' }
LmLayoutBasket >> hasPrevious [

	^ position > 1
]

{ #category : 'testing' }
LmLayoutBasket >> isEmpty [

	^ bids isEmpty
]

{ #category : 'browsing' }
LmLayoutBasket >> next [
	"Move to the following bid in the ranking, if any, and answer the current one."

	self hasNext ifTrue: [ position := position + 1 ].
	^ self current
]

{ #category : 'browsing' }
LmLayoutBasket >> previous [
	"Move back to the preceding bid in the ranking, if any, and answer the current one."

	self hasPrevious ifTrue: [ position := position - 1 ].
	^ self current
]

{ #category : 'accessing' }
LmLayoutBasket >> profile [
	"Answer the profile of the graph the bids are for."

	^ profile
]

{ #category : 'accessing' }
LmLayoutBasket >> ranking [

	^ ranking
]

{ #category : 'initialization' }
LmLayoutBasket >> setProfile: aProfile ranking: aRanking [

	profile := aProfile.
	ranking := aRanking.
	bids := OrderedCollection new.
	position := 1
]

{ #category : 'accessing' }
LmLayoutBasket >> targetWidth [
	"Answer the width the drawing should keep within, or nil when there is no width goal."

	^ targetWidth
]

{ #category : 'accessing' }
LmLayoutBasket >> targetWidth: aNumber [
	"Set the width the drawing should keep within: selectors that can reach it bid layouts configured for it, the others say why they cannot."

	targetWidth := aNumber
]

{ #category : 'accessing' }
LmLayoutBasket >> valueOf: aBid [
	"Answer the value my ranking gives aBid, between 0 and 1."

	^ ranking valueOf: aBid
]
