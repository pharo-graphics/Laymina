"
I run the stress majorization of an `LmStressLayout` on one connected level: I hold the centers of the nodes, the ideal distance and the weight of every pair, and improve the centers one pass at a time.

```
   pair (a, c): ideal distance 2 units (2 edges apart), now 3.5
   a ----------- b ----------- c     -> each pass moves every center
   a ------- b ------- c                toward where all its pairs
                                        are closest to their ideal
```

## Examples

```
LmBlocGraphBuilder exampleStress
```

## Usage

1. `LmStressLayout>>runOn:` creates me at the positions of its initial layout.
2. `LmStressLayout>>place:` sends `run` then `placement`; a client may also send `step` and read `stress`.

## Implementation Notes

1. **Ideal distances** (`hopCounts`): a breadth-first walk from each node gives the number of edges to every other one, edges taken both ways; the ideal distance of a pair is that number times the unit, `edgeLength` plus the mean node diagonal. The weight of a pair is the inverse square of its ideal distance.
2. **A pass** (`step`): each node in turn moves to the weighted mean, over every other node j, of the point on the line from j through it at the ideal distance from j. Moving a node uses the moves already made in the pass (Gauss-Seidel).
3. **Stop** (`run`): every ten passes, the stress (`stress`, the weighted sum of squared errors over pairs) is compared with the previous one: the run stops when it changes by less than a ten thousandth, when it is almost zero (a millionth per pair) or after `iterations` passes. Centers are kept in two arrays of floats, x and y, and the matrices are computed once, to keep the inner loop free of allocations.

Costs: n² per pass and per stress, n² memory for the matrices.
"
Class {
	#name : 'LmStressRun',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'level',
		'nodes',
		'iterationCount',
		'xs',
		'ys',
		'ideals',
		'weights'
	],
	#category : 'Laymina-Layouts-Force',
	#package : 'Laymina',
	#tag : 'Layouts-Force'
}

{ #category : 'private' }
LmStressRun >> computeIdealsAndWeights [
	"The ideal distance of a pair is the number of edges between them times the unit length, edgeLength plus the mean node diagonal; its weight is the inverse square of that distance, 0 for a node with itself or a pair in two components."

	| unit |
	unit := layout edgeLength + self meanDiagonal max: 1.
	ideals := self hopCounts collect: [ :row | row collect: [ :each | each * unit ] ].
	weights := ideals collect: [ :row |
		           row collect: [ :each |
			           (each > 0 and: [ each < Float infinity ])
				           ifTrue: [ 1 / each squared ]
				           ifFalse: [ 0 ] ] ]
]

{ #category : 'private' }
LmStressRun >> hopCounts [
	"Answer, for each node, an array of the number of edges on a shortest path from it to every node, edges taken in both directions."

	| indexes |
	indexes := IdentityDictionary new.
	nodes doWithIndex: [ :each :index | indexes at: each put: index ].
	^ nodes collect: [ :each | self hopCountsFrom: each indexes: indexes ]
]

{ #category : 'private' }
LmStressRun >> hopCountsFrom: aNode indexes: aDictionary [
	"Answer the number of edges from aNode to every node, in the order of aDictionary (node -> index): a breadth-first walk; infinity for a node it does not reach."

	| hops todo |
	hops := Array new: nodes size withAll: Float infinity.
	hops at: (aDictionary at: aNode) put: 0.
	todo := OrderedCollection with: aNode.
	[ todo isEmpty ] whileFalse: [
		| current next unvisited |
		current := todo removeFirst.
		next := (hops at: (aDictionary at: current)) + 1.
		unvisited := (level neighborsOf: current) select: [ :each | (hops at: (aDictionary at: each)) = Float infinity ].
		unvisited do: [ :each | hops at: (aDictionary at: each) put: next ].
		todo addAll: unvisited ].
	^ hops
]

{ #category : 'running' }
LmStressRun >> iterationCount [

	^ iterationCount
]

{ #category : 'private' }
LmStressRun >> meanDiagonal [

	nodes isEmpty ifTrue: [ ^ 0 ].
	^ (nodes inject: 0 into: [ :sum :each | sum + (level extentOf: each) r ]) / nodes size
]

{ #category : 'private' }
LmStressRun >> moveNodeAt: anIndex [
	"Move the node at anIndex to the weighted mean, over every other node, of the point on the line from that node through it, at their ideal distance."

	| idealRow weightRow x y sumX sumY total |
	idealRow := ideals at: anIndex.
	weightRow := weights at: anIndex.
	x := xs at: anIndex.
	y := ys at: anIndex.
	sumX := 0.0.
	sumY := 0.0.
	total := 0.0.
	1 to: nodes size do: [ :j |
		| weight |
		weight := weightRow at: j.
		weight > 0 ifTrue: [
			| dx dy scale wantedX wantedY |
			dx := x - (xs at: j).
			dy := y - (ys at: j).
			scale := (idealRow at: j) / ((dx * dx + (dy * dy)) sqrt max: 1.0e-9).
			wantedX := (xs at: j) + (dx * scale).
			wantedY := (ys at: j) + (dy * scale).
			sumX := sumX + (wantedX * weight).
			sumY := sumY + (wantedY * weight).
			total := total + weight ] ].
	total > 0 ifFalse: [ ^ self ].
	xs at: anIndex put: sumX / total.
	ys at: anIndex put: sumY / total
]

{ #category : 'running' }
LmStressRun >> placement [
	"Answer the placement of the nodes at their current centers."

	| placement |
	placement := LmPlacement on: level.
	nodes doWithIndex: [ :each :index | placement centerAt: each put: (xs at: index) @ (ys at: index) ].
	^ placement
]

{ #category : 'running' }
LmStressRun >> run [
	"Step until the iterations are done, or until, over ten steps, the stress changes by less than a ten thousandth of itself or gets almost zero (a millionth per pair of nodes: the graph can then be drawn with its ideal distances, and the stress shrinks geometrically without ever changing little relatively). The stress costs as much as a step, hence a check every ten steps only."

	| previous floor |
	previous := self stress.
	floor := nodes size * (nodes size - 1) / 2 * 1.0e-6.
	[ iterationCount < layout iterations and: [ previous > floor ] ] whileTrue: [
		self step.
		(iterationCount \\ 10 = 0 or: [ iterationCount = layout iterations ]) ifTrue: [
			| current |
			current := self stress.
			(previous - current) abs <= (previous * 1.0e-4) ifTrue: [ ^ self ].
			previous := current ] ]
]

{ #category : 'initialization' }
LmStressRun >> setLayout: aStressLayout level: aLevel [
	"Start from the positions of the initial layout, or, when aLevel has previous centers, from those (new nodes near their neighbors)."

	| start centers |
	layout := aStressLayout.
	level := aLevel.
	nodes := aLevel nodes asArray.
	start := layout initialLayout place: aLevel.
	centers := aLevel hasPrevious
		           ifTrue: [ aLevel startCentersFrom: start ]
		           ifFalse: [
			           | dictionary |
			           dictionary := IdentityDictionary new.
			           nodes do: [ :each | dictionary at: each put: (start centerOf: each) ].
			           dictionary ].
	xs := nodes collect: [ :each | (centers at: each) x asFloat ].
	ys := nodes collect: [ :each | (centers at: each) y asFloat ].
	self computeIdealsAndWeights.
	iterationCount := 0
]

{ #category : 'running' }
LmStressRun >> step [
	"Move each node, one after the other, to the weighted mean of the points where every other node would like it (moveNodeAt:). Each move lowers the stress (localized stress majorization)."

	1 to: nodes size do: [ :each | self moveNodeAt: each ].
	iterationCount := iterationCount + 1
]

{ #category : 'running' }
LmStressRun >> stress [
	"Answer the stress of the current centers: the sum over pairs of nodes of the squared difference between their distance and their ideal distance, weighted by the inverse square of the ideal distance, so that every pair counts in proportion to its relative error."

	| sum |
	sum := 0.0.
	1 to: nodes size do: [ :i |
		| idealRow weightRow x y |
		idealRow := ideals at: i.
		weightRow := weights at: i.
		x := xs at: i.
		y := ys at: i.
		i + 1 to: nodes size do: [ :j |
			| weight |
			weight := weightRow at: j.
			weight > 0 ifTrue: [
				| dx dy error |
				dx := x - (xs at: j).
				dy := y - (ys at: j).
				error := (dx * dx + (dy * dy)) sqrt - (idealRow at: j).
				sum := sum + (error * error * weight) ] ] ].
	^ sum
]
