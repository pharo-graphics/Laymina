"
I look for an order of the nodes of a level around a circle whose edges, drawn as chords, cross less (GraphDrawing's crossing optimization of its circle layout, whose code is left unfinished). `LmCircleLayout` uses me when its `nodeOrder` is `#fewerCrossings`.

```
   level order: a b c d          fewer crossings: a b d c
        a ---- b                       a ---- b
        | \  / |                       |      |
        |  \/  |  chords cross         |      |  no crossing
        |  /\  |                       |      |
        d ---- c                       c ---- d
   edges a-c, b-d, a-b, c-d: the reordered circle draws them apart
```

## Examples

```
LmBlocGraphBuilder exampleCircleFewerCrossings
```

## Design Rationale

- **A heuristic.** Finding the order of fewest crossings on a circle is NP-hard; I follow the two steps of Baur and Brandes: a connectivity-based start order that keeps neighbors close, then sifting, which moves each node in turn to its best place around the circle.
- **Never worse than given.** Sifting only improves an order locally, and a good order of the user (a ring in ring order) may be lost by the connectivity start. Both starts are sifted and the better result is kept, the given one on a tie.
- **Counting by swaps.** Moving a node one place, by swapping it with its neighbor, changes only the crossings between an edge of each of the two (with four distinct ends), and each of those flips: the change costs the product of their degrees instead of a full count.
- Edge directions are ignored; loops never cross; parallel edges count once each.

## Usage

1. `LmCircleLayout>>orderedLevelOf:` creates me with `on:` on the level of its ring, sends `reduce` and reads `order`, then throws me away.
2. `crossings` answers the crossings of my current order; `order:` sets one.

## Implementation Notes

1. **Start** (`greedyOrder`): the next node is the one with the most neighbors already placed, then the fewest neighbors left, then the first in level order.
2. **Sifting** (`sift:`): the node is taken out and walked once around the others by swaps; the place with the lowest cumulative change (`swapDeltaOf:with:in:`) wins if it is below zero. A pass sifts every node; passes repeat until one improves nothing, ten at most (`siftFrom:`).
3. **Crossing test** (`chord:crosses:in:`): with the nodes numbered around the circle, two chords with four distinct ends cross when exactly one end of the second lies between the ends of the first.

Costs: a pass costs about the sum over nodes of their degree times the number of edges; `crossings` is quadratic in the edges. A graph of 66 nodes and 146 edges takes about a second.

References: M. Baur, U. Brandes, Crossing reduction in circular layouts, 2004.
"
Class {
	#name : 'LmCircularCrossingReducer',
	#superclass : 'Object',
	#instVars : [
		'level',
		'order',
		'positions',
		'incident'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'instance creation' }
LmCircularCrossingReducer class >> on: aLevel [
	"Answer a reducer of the crossings of aLevel drawn on a circle, starting from the order of its nodes."

	^ self new setLevel: aLevel
]

{ #category : 'private' }
LmCircularCrossingReducer >> bestPlaceOf: aNode among: aSequence [
	"Answer the number of nodes of aSequence (the others, in their order) aNode is best put after, associated with the change of crossings it brings: aNode is walked once around the circle, from before the first node, by swaps with its next neighbor, each changing the crossings by swapDeltaOf:with:in:."

	| walk delta best bestIndex |
	walk := IdentityDictionary new.
	walk at: aNode put: 0.
	aSequence doWithIndex: [ :each :index | walk at: each put: index ].
	delta := 0.
	best := 0.
	bestIndex := 0.
	aSequence doWithIndex: [ :each :index |
		delta := delta + (self swapDeltaOf: aNode with: each in: walk).
		walk at: each put: index - 1.
		walk at: aNode put: index.
		delta < best ifTrue: [
			best := delta.
			bestIndex := index ] ].
	^ bestIndex -> best
]

{ #category : 'private' }
LmCircularCrossingReducer >> chord: aChord crosses: anotherChord in: aDictionary [
	"Answer whether aChord crosses anotherChord, each an association between its two end nodes, the nodes being on a circle at the positions of aDictionary: their four ends are distinct and exactly one end of anotherChord lies between the ends of aChord."

	| a b c d low high |
	a := aChord key.
	b := aChord value.
	c := anotherChord key.
	d := anotherChord value.
	(a == c or: [ a == d or: [ b == c or: [ b == d ] ] ]) ifTrue: [ ^ false ].
	low := (aDictionary at: a) min: (aDictionary at: b).
	high := (aDictionary at: a) max: (aDictionary at: b).
	^ ((aDictionary at: c) between: low and: high) ~= ((aDictionary at: d) between: low and: high)
]

{ #category : 'accessing' }
LmCircularCrossingReducer >> crossings [
	"Answer the number of pairs of edges that cross when the nodes are on a circle in my order: two chords cross when their four ends are distinct and interleave. Loops never cross; parallel edges count once each."

	| chords count |
	chords := level edges reject: [ :each | each source == each target ] thenCollect: [ :each | each source -> each target ].
	count := 0.
	1 to: chords size do: [ :i |
		i + 1 to: chords size do: [ :j |
		(self chord: (chords at: i) crosses: (chords at: j) in: positions) ifTrue: [ count := count + 1 ] ] ].
	^ count
]

{ #category : 'private' }
LmCircularCrossingReducer >> greedyOrder [
	"Answer the nodes in a connectivity-based order (after Baur and Brandes): the next node is the one with the most neighbors already placed, then the fewest neighbors not placed yet, then the first in level order. Neighbors end up close to each other, so edges are short chords."

	| placedNeighbors remaining result |
	placedNeighbors := IdentityDictionary new.
	level nodes do: [ :each | placedNeighbors at: each put: 0 ].
	remaining := level nodes asOrderedCollection.
	result := OrderedCollection new.
	[ remaining isEmpty ] whileFalse: [
		| next |
		next := remaining inject: remaining first into: [ :best :each |
			        (self is: each betterThan: best among: placedNeighbors)
				        ifTrue: [ each ]
				        ifFalse: [ best ] ].
		remaining remove: next.
		result add: next.
		(incident at: next) do: [ :each | placedNeighbors at: each put: (placedNeighbors at: each) + 1 ] ].
	^ result
]

{ #category : 'private' }
LmCircularCrossingReducer >> is: aNode betterThan: anotherNode among: aDictionary [
	"Answer whether aNode should be placed before anotherNode, aDictionary counting the placed neighbors of each node."

	| placed otherPlaced |
	placed := aDictionary at: aNode.
	otherPlaced := aDictionary at: anotherNode.
	placed = otherPlaced ifFalse: [ ^ placed > otherPlaced ].
	^ (incident at: aNode) size - placed < ((incident at: anotherNode) size - otherPlaced)
]

{ #category : 'accessing' }
LmCircularCrossingReducer >> order [
	"Answer the nodes in their order around the circle."

	^ order
]

{ #category : 'accessing' }
LmCircularCrossingReducer >> order: aSequence [

	order := aSequence asArray.
	positions := IdentityDictionary new.
	order doWithIndex: [ :each :index | positions at: each put: index ]
]

{ #category : 'reducing' }
LmCircularCrossingReducer >> reduce [
	"Replace my order by one with fewer crossings. Sifting (siftFrom:) improves a start order locally, so two starts are tried, the order I hold and a connectivity-based one, and the order of fewer crossings is kept, my own on a tie: a good order given by the user is never made worse."

	| fromGiven givenCrossings fromGreedy |
	fromGiven := self siftFrom: order.
	givenCrossings := self crossings.
	fromGreedy := self siftFrom: self greedyOrder.
	self crossings < givenCrossings ifFalse: [ self order: fromGiven ]
]

{ #category : 'initialization' }
LmCircularCrossingReducer >> setLevel: aLevel [

	level := aLevel.
	incident := IdentityDictionary new.
	aLevel nodes do: [ :each | incident at: each put: OrderedCollection new ].
	aLevel edges do: [ :each |
		each source == each target ifFalse: [
			(incident at: each source) add: each target.
			(incident at: each target) add: each source ] ].
	self order: aLevel nodes
]

{ #category : 'private' }
LmCircularCrossingReducer >> sift: aNode [
	"Move aNode to the place around the circle where it crosses the fewest edges (bestPlaceOf:among:). Answer whether it moved to a better place."

	| others best |
	order size < 4 ifTrue: [ ^ false ].
	others := order copyWithout: aNode.
	best := self bestPlaceOf: aNode among: others.
	best value < 0 ifFalse: [ ^ false ].
	self order: (others first: best key) , { aNode } , (others allButFirst: best key).
	^ true
]

{ #category : 'private' }
LmCircularCrossingReducer >> siftFrom: aSequence [
	"Answer the order reached from aSequence by sifting passes, each moving every node to its best place, until a pass improves nothing or after ten passes."

	| passes improved |
	self order: aSequence.
	passes := 0.
	[
		improved := false.
		order copy do: [ :each | (self sift: each) ifTrue: [ improved := true ] ].
		passes := passes + 1.
		improved and: [ passes < 10 ] ] whileTrue.
	^ order
]

{ #category : 'private' }
LmCircularCrossingReducer >> swapDeltaOf: aNode with: aNeighbor in: aDictionary [
	"Answer how the number of crossings changes when aNode and aNeighbor, next to each other on the circle, swap places: only the pairs of an edge of aNode and an edge of aNeighbor with four distinct ends change, and each of them flips, from crossing to not crossing or back."

	| delta |
	delta := 0.
	(incident at: aNode) do: [ :a |
		a == aNeighbor ifFalse: [
			(incident at: aNeighbor) do: [ :b |
				(b == aNode or: [ b == a ]) ifFalse: [
					delta := delta + ((self chord: aNode -> a crosses: aNeighbor -> b in: aDictionary)
						          ifTrue: [ -1 ]
						          ifFalse: [ 1 ]) ] ] ] ].
	^ delta
]
