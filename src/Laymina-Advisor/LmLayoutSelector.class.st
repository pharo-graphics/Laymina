"
I hold the knowledge of when one kind of layout fits a graph: given an `LmLayoutBasket`, I put in it zero or more `LmLayoutBid`s for the graph of its profile, each a configured layout with its fit, cost and reasons. My subclasses are one per kind of layout; `LmLayoutAdvisor` passes the basket to all of them.

## Examples

```
LmLayoutAdvisor exampleCollectionHierarchy
```

## Design Rationale

- **Knowledge beside the layouts.** Layouts stay about placing nodes, with their parameters; what they are good at and what they cost lives in their selector. A new layout brings its own selector, found by `LmLayoutAdvisor` as one of my subclasses, without changing the other selectors.
- **Bids instead of first-match rules.** The fits reproduce the rules of `LmAutomaticLayout`, in its order: a rule that came first fits better (grid 1 for no edge, force 0.95 from 1000 nodes, circle 0.9, centered circle 0.85, tree or balloon tree 0.8, layered 0.7, stress or force 0.4). Below them, selectors also bid second choices (0.1 to 0.6), so that the basket offers a ranked list, not one layout.
- **Zero, one or more bids.** A selector bids nothing for a graph its layout does not fit (a circle for a graph that is not a ring), and may bid its layout twice with different parameters.
- **The cost comes from the profile** (`costFor:`): the costs the layouts document, in elementary steps, such as iterations times n log n for force.

## Usage

1. `LmLayoutAdvisor>>initialize` creates one instance of each of my subclasses; they keep no state, so one instance serves any number of graphs.
2. `LmLayoutAdvisor>>basketForProfile:` sends `bidOn:` with the basket of the level to lay out.
3. A subclass defines `name` (the kind, as `LmAutomaticLayout` names it), `newLayout`, `costFor:` and `bidOn:`, which usually sends `bid:because:on:`.

## Invariants and Assumptions

- Fits are between 0 and 1; costs are 1 at least; every bid has one reason at least.
"
Class {
	#name : 'LmLayoutSelector',
	#superclass : 'Object',
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'instances' }
LmLayoutSelector class >> instanceDefault [
	"A selector of my kind, inherited by every selector."

	<sampleInstance>
	^ self new
]

{ #category : 'bidding' }
LmLayoutSelector >> bid: aFit because: aString on: aBasket [
	"Add to aBasket a bid of a new layout of my kind, fitting by aFit for the reason aString, at the cost of my layout on the graph of aBasket."

	self
		bid: self newLayout
		fit: aFit
		because: aString
		on: aBasket
]

{ #category : 'bidding' }
LmLayoutSelector >> bid: aLayout fit: aFit because: aString on: aBasket [
	"Add to aBasket a bid of aLayout, configured by me, fitting by aFit for the reason aString, at the cost of my layout on the graph of aBasket."

	aBasket add: ((LmLayoutBid
		  name: self name
		  layout: aLayout
		  fit: aFit
		  cost: ((self costFor: aBasket profile) max: 1) rounded)
			 because: aString;
			 yourself)
]

{ #category : 'bidding' }
LmLayoutSelector >> bidOn: aBasket [
	"Add to aBasket my bids for the graph of its profile: none when my kind of layout does not fit it, otherwise each with its fit, cost and reasons."

	^ self subclassResponsibility
]

{ #category : 'bidding' }
LmLayoutSelector >> costFor: aProfile [
	"Answer the estimated number of elementary steps my layout takes on the graph aProfile describes: an order of magnitude, from the costs the layout documents."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
LmLayoutSelector >> name [
	"Answer the kind of layout I propose, as LmAutomaticLayout names it."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
LmLayoutSelector >> newLayout [
	"Answer a new layout of my kind, configured for my proposals."

	^ self subclassResponsibility
]
