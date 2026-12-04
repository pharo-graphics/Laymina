"
I am a bid of a layout for a graph, put in an `LmLayoutBasket` by an `LmLayoutSelector`: a configured layout, ready to place the level, with the kind it is (`name`, as `LmAutomaticLayout` names kinds) and the facts a ranking compares: how well it fits the shape of the graph (`fit`, between 0 and 1), what it is estimated to cost (`cost`, elementary steps), and the reasons of its fit, in words.

## Examples

```
LmLayoutBid instanceGrid
```

## Design Rationale

- **Facts, not one score.** A bid does not rank itself: an `LmBidRanking` weighs its facts with `LmBidCriterion`s, so that the same bids rank differently for a user who wants the best fit and for one who wants speed.
- **A configured instance, not a class.** A selector may bid the same layout twice with other parameters (another orientation, a width limit), and each bid must be placeable as it is.
- **Reasons in words**, added with `because:`, so that tools show why a layout was proposed; later stages (measures) may add theirs.
- **The cost is an order of magnitude**, from the costs the layouts document (`LmLayoutSelector>>costFor:`), not a measure.

## Usage

1. `LmLayoutSelector>>bid:because:on:` creates me with `name:layout:fit:cost:` and adds a reason.
2. `LmLayoutBasket` ranks me among the other bids; whoever browses it reads my facts and reasons, then places a level with my `layout`.
3. My facts do not change once I am in a basket; my reasons may grow; my layout is a fresh one, owned by whoever uses it.
"
Class {
	#name : 'LmLayoutBid',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'reasons',
		'name',
		'fit',
		'cost'
	],
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'instances' }
LmLayoutBid class >> instanceGrid [
	"A bid of a grid, for a graph of ten nodes without edges."

	<sampleInstance>
	^ (self
		   name: #grid
		   layout: LmGridLayout new
		   fit: 1
		   cost: 10)
		  because: 'no edge: nodes only need places';
		  yourself
]

{ #category : 'instance creation' }
LmLayoutBid class >> name: aSymbol layout: aLayout fit: aFit cost: aCost [
	"Answer a bid of aLayout, of the kind aSymbol, fitting the graph by aFit between 0 and 1, estimated to cost aCost steps, without reasons yet (see because:)."

	^ self new
		  setName: aSymbol
		  layout: aLayout
		  fit: aFit
		  cost: aCost
]

{ #category : 'accessing' }
LmLayoutBid >> because: aString [
	"Add aString to the reasons of my fit, in words."

	reasons add: aString
]

{ #category : 'accessing' }
LmLayoutBid >> cost [
	"Answer the estimated number of elementary steps my layout takes to place the graph: an order of magnitude, not a measure."

	^ cost
]

{ #category : 'accessing' }
LmLayoutBid >> fit [
	"Answer how well my layout fits the graph, between 0 and 1, as my selector judges from the shape of the graph."

	^ fit
]

{ #category : 'accessing' }
LmLayoutBid >> layout [

	^ layout
]

{ #category : 'accessing' }
LmLayoutBid >> name [
	"Answer the kind of layout I propose, as LmAutomaticLayout names it (#grid, #layered, ...)."

	^ name
]

{ #category : 'printing' }
LmLayoutBid >> printOn: aStream [

	aStream << name << ' (fit ' << (fit printShowingDecimalPlaces: 2) << ', cost '.
	aStream print: cost.
	aStream << ')'
]

{ #category : 'accessing' }
LmLayoutBid >> reasons [

	^ reasons
]

{ #category : 'initialization' }
LmLayoutBid >> setName: aSymbol layout: aLayout fit: aFit cost: aCost [

	name := aSymbol.
	layout := aLayout.
	fit := aFit.
	cost := aCost.
	reasons := OrderedCollection new
]
