"
I lay out a level around one node, its focus (AntV G6's radial): the focus in the middle, every other node on the ring of its distance from the focus, counted in edges taken both ways, and the nodes the focus cannot reach on one more ring outside. I suit exploring around one class or package: its neighbors, then theirs. See `LmConcentricLayout` for the rings.

```
            [x]           [y]           ring 2: two edges away
                 [a]   [b]               ring 1: neighbors of f
           [z]     [f]                   the focus in the middle
                 [c]
                                [u]      last ring: unreachable
```

## Examples

```
LmFocusLayout exampleAroundAClass.
LmFocusLayout exampleRelaxation
```

## Design Rationale

- Unlike `LmRadialTreeLayout`, which draws a spanning tree, every edge counts here: a node joined to the focus by any path is on the ring of its shortest one.
- I am a concentric layout whose rings are distances: I only replace how nodes are sorted into rings (`ringsOf:`), and keep ring radii, `ringGap`, `equidistant` and the circle parameters. `levelWidth` and `value:` mean nothing here.
- Within a ring, nodes start in the order of a breadth-first walk from the focus, then I relax their angles, as G6 does (`sweeps`, 4 by default, 0 keeps the walk order): each ring in turn, outward then inward, turns its nodes toward the mean angle of their neighbors on the ring before (or after), sorted by those angles and packed around the circle with their spacing (`LmRingPacking`). A turn is kept only when it shortens the edges of the ring, so a sweep never makes them longer in all. Rings and radii do not change. On the large class tree, 123 crossings become none and edges get half as long; on the Monticello graph, 210 crossings become 104 (see `LmFocusLayout exampleRelaxation`). On a small graph it may trade a few crossings for shorter edges (state machine: 0 to 3).
- The focus is a model (`focus:`); when it is not set or not in the level, the first node is the focus.

## Usage

1. Users create me (`LmFocusLayout new`), set the focus model and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters are those of `LmConcentricLayout` but its level width; `focus:` is not a parameter, a model cannot be edited in a form.
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmFocusLayout',
	#superclass : 'LmConcentricLayout',
	#instVars : [
		'focus',
		'sweeps'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmFocusLayout class >> description [

	^ 'Puts one node in the middle and every other node on the ring of its distance from it, edges taken both ways.'
]

{ #category : 'examples' }
LmFocusLayout class >> exampleAroundAClass [
	"Inspect the large class tree laid out around its first class."

	<example>
	^ self largeTreeSample graph computeLayout inspect
]

{ #category : 'examples' }
LmFocusLayout class >> exampleRelaxation [
	"Inspect the crossings and edge length of the large class tree around its first class, rings in breadth-first order and relaxed: 123 crossings become none, edges get half as long."

	<example>
	^ (#( 0 4 ) collect: [ :count |
		   | graph metrics |
		   graph := self largeTreeSample graph.
		   graph layout: (self new
			    sweeps: count;
			    yourself).
		   metrics := graph computeLayout metrics.
		   count -> {
			   metrics crossings.
			   metrics edgeLength rounded } ]) inspect
]

{ #category : 'instances' }
LmFocusLayout class >> instanceEquidistant [
	"Rings evenly spaced, so that distances from the focus read at a glance."

	<sampleInstance>
	^ self new
		  equidistant: true;
		  yourself
]

{ #category : 'instances' }
LmFocusLayout class >> instanceUnrelaxed [
	"Rings in breadth-first order, as before angle relaxation."

	<sampleInstance>
	^ self new
		  sweeps: 0;
		  yourself
]

{ #category : 'describing' }
LmFocusLayout class >> layoutName [

	^ 'Around a focus'
]

{ #category : 'describing' }
LmFocusLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #sweeps)
		label: 'Sweeps';
		default: 4;
		minimum: 0;
		help:
			'Number of passes turning each ring toward its neighbors on the inner ring, then on the outer one (angle relaxation, as G6 does): edges get shorter and cross less. 0 keeps the breadth-first order of each ring.'
]

{ #category : 'samples' }
LmFocusLayout class >> sampleClassTree [

	<layoutSample>
	^ self largeTreeSample
		  description:
			  'Sixty classes of the Collection hierarchy around the first one. Set Sweeps to 0 to see the rings in breadth-first order (123 crossings), back to 4 to see their angles relaxed (none).';
		  yourself
]

{ #category : 'describing' }
LmFocusLayout class >> valueParametersOn: aBuilder [
	"Rings are distances from the focus: no value makes them."

	
]

{ #category : 'relaxing' }
LmFocusLayout >> angleOf: aNode in: aPlacement [

	| center |
	center := aPlacement centerOf: aNode.
	^ center y arcTan: center x
]

{ #category : 'relaxing' }
LmFocusLayout >> edgeLengthOf: aRing of: aLevel in: aPlacement [
	"Answer the total length, center to center, of the edges of aLevel with an end in aRing."

	^ aRing nodes inject: 0 into: [ :sum :each |
		  (aLevel neighborsOf: each)
			  inject: sum
			  into: [ :total :neighbor | total + ((aPlacement centerOf: each) distanceTo: (aPlacement centerOf: neighbor)) ] ]
]

{ #category : 'accessing' }
LmFocusLayout >> focus [

	^ focus
]

{ #category : 'accessing' }
LmFocusLayout >> focus: aModel [
	"Put the node of aModel in the middle; the first node when nil or not in the level."

	focus := aModel
]

{ #category : 'initialization' }
LmFocusLayout >> initialize [

	super initialize.
	sweeps := 4
]

{ #category : 'relaxing' }
LmFocusLayout >> meanAngleOf: aCollection in: aPlacement ifNone: aBlock [
	"Answer the circular mean of the angles of the nodes of aCollection, in -pi to pi: the angle of the sum of their unit vectors, so that angles on both sides of pi average near pi. Answer the value of aBlock when aCollection is empty or the vectors cancel out."

	| sum |
	sum := aCollection inject: 0 @ 0 into: [ :total :each |
		       | angle |
		       angle := self angleOf: each in: aPlacement.
		       total + (angle cos @ angle sin) ].
	sum r < 1.0e-9 ifTrue: [ ^ aBlock value ].
	^ sum y arcTan: sum x
]

{ #category : 'placing' }
LmFocusLayout >> place: aLevel [
	"Put the focus in the middle and the other nodes on the rings of their distance from it, each ring in breadth-first order, then relax the angles sweeps times."

	| placement rings radii |
	placement := LmPlacement on: aLevel.
	aLevel isEmpty ifTrue: [ ^ placement ].
	rings := (self ringsOf: aLevel) collect: [ :each | (aLevel restrictedTo: each) reorderedAs: each ].
	radii := self radiiOf: rings.
	rings with: radii do: [ :ring :radius | self placeRingOf: ring in: placement atLeast: radius ].
	sweeps timesRepeat: [ self relax: rings of: aLevel in: placement ].
	^ placement
]

{ #category : 'relaxing' }
LmFocusLayout >> place: aRing at: aCollectionOfAngles in: aPlacement [
	"Put the nodes of aRing, in their order, on their circle as close as their spacing allows to aCollectionOfAngles."

	| radius angles |
	radius := (aPlacement centerOf: aRing nodes first) r.
	angles := LmRingPacking
		          pack: aCollectionOfAngles
		          separations: ((self spacingsOf: aRing) collect: [ :each | (each / (2 * radius) min: 1) arcSin * 2 ]).
	aRing nodes with: angles do: [ :each :angle | aPlacement centerAt: each put: angle cos @ angle sin * radius ]
]

{ #category : 'relaxing' }
LmFocusLayout >> relax: aCollectionOfLevels of: aLevel in: aPlacement [
	"Turn each ring, from the second one out, toward the inner ring, then each ring back from the outer one: each node aims at the mean angle of its neighbors on the ring it is turned toward."

	| rings |
	rings := aCollectionOfLevels asArray.
	2 to: rings size do: [ :index |
		self
			turn: (rings at: index)
			toward: (rings at: index - 1)
			of: aLevel
			in: aPlacement ].
	rings size - 1 to: 2 by: -1 do: [ :index |
		self
			turn: (rings at: index)
			toward: (rings at: index + 1)
			of: aLevel
			in: aPlacement ]
]

{ #category : 'private' }
LmFocusLayout >> ringsOf: aLevel [
	"Answer the nodes of aLevel by distance from the focus, edges taken both ways, in the order of a breadth-first walk from it; the nodes it cannot reach make one last ring."

	| start rings seen ring unreachable |
	start := aLevel nodes detect: [ :each | each model = focus ] ifNone: [ aLevel nodes first ].
	seen := IdentitySet with: start.
	rings := OrderedCollection new.
	ring := OrderedCollection with: start.
	[ ring isEmpty ] whileFalse: [
		| next |
		rings add: ring.
		next := OrderedCollection new.
		ring do: [ :node |
			(aLevel neighborsOf: node) do: [ :each |
				(seen includes: each) ifFalse: [
					seen add: each.
					next add: each ] ] ].
		ring := next ].
	unreachable := aLevel nodes reject: [ :each | seen includes: each ].
	unreachable ifNotEmpty: [ rings add: unreachable ].
	^ rings
]

{ #category : 'accessing' }
LmFocusLayout >> sweeps [

	^ sweeps
]

{ #category : 'accessing' }
LmFocusLayout >> sweeps: anInteger [
	"Set how many times the angles of the rings are relaxed, outward then inward, after the breadth-first placement: 0 keeps it."

	sweeps := anInteger
]

{ #category : 'relaxing' }
LmFocusLayout >> targetsOf: aRing toward: anOtherRing of: aLevel in: aPlacement [
	"Answer, for each node of aRing, the mean angle of its neighbors in anOtherRing, or its own angle when it has none there."

	| others targets |
	others := anOtherRing nodes asIdentitySet.
	targets := IdentityDictionary new.
	aRing nodes do: [ :each |
		targets at: each put: (self
			 meanAngleOf: ((aLevel neighborsOf: each) select: [ :neighbor | others includes: neighbor ])
			 in: aPlacement
			 ifNone: [ self angleOf: each in: aPlacement ]) ].
	^ targets
]

{ #category : 'relaxing' }
LmFocusLayout >> turn: aRing toward: anOtherRing of: aLevel in: aPlacement [
	"Move the nodes of aRing around their circle toward the mean angle of their neighbors in anOtherRing, in the order of those angles, keeping their spacing (LmRingPacking). Keep the move only when it makes the edges of aRing shorter in all."

	| targets order before length |
	aRing size < 2 ifTrue: [ ^ self ].
	targets := self
		           targetsOf: aRing
		           toward: anOtherRing
		           of: aLevel
		           in: aPlacement.
	order := aRing nodes asArray sort: [ :a :b | (targets at: a) <= (targets at: b) ].
	before := aRing nodes collect: [ :each | each -> (aPlacement centerOf: each) ].
	length := self edgeLengthOf: aRing of: aLevel in: aPlacement.
	self place: (aRing reorderedAs: order) at: (order collect: [ :each | targets at: each ]) in: aPlacement.
	(self edgeLengthOf: aRing of: aLevel in: aPlacement) < length ifFalse: [
		before do: [ :each | aPlacement centerAt: each key put: each value ] ]
]
