"
I put the nodes of a level on concentric rings ranked by a value: the nodes with the highest value in the middle, then rings growing outward as values decrease (Cytoscape.js's concentric layout). The value of a node is its number of neighbors in the level, or what a block answers for its model (`value:`). I suit graphs with a few hubs and many satellites, where importance should read as distance from the center.

```
                  b1      b2              value 9:  hub
             b8       a1       b3         value 5:  a1 a2 a3 a4   (ring 1)
                                          value 1:  b1 .. b8      (ring 2)
           a4        [hub]       a2
                                          a ring takes the values within
             b7       a3       b4         levelWidth of its first one;
                                          rings are ringGap apart, or
                  b6      b5              evenly spaced when equidistant
```

## Examples

```
LmConcentricLayout exampleHubs
```

## Design Rationale

- I am an `LmCircleLayout`: each ring is placed by `LmCircleLayout>>placeRingOf:in:atLeast:`, so a ring is as small as its nodes allow and shares the parameters of a circle (`gap` along a ring, `startAngle`, `sweepAngle`, `nodeOrder`, the latter applied to the edges inside each ring).
- Rings are made as Cytoscape.js does: nodes sorted by decreasing value (ties keep the level order), a new ring starting at the first node whose value is `levelWidth` or more below the first value of the current ring. A `levelWidth` of 0 (the default) means a quarter of the largest value, so a few rings whatever the scale of the values.
- The first ring is in the middle: alone, its node is at the center; several nodes form a small circle. Each next ring keeps `ringGap` between its nodes and those of the ring inside it, measured with the half diagonals of the nodes, so rings never overlap.
- With `equidistant`, every ring is as far from the previous one as the widest step needs, so rings are evenly spaced and values read as distances.

## Usage

1. Users create me (`LmConcentricLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`, add to those of `LmCircleLayout`:
	- `ringGap` (20): space between the nodes of two neighbor rings.
	- `levelWidth` (0): range of values a ring takes; 0 for a quarter of the largest value.
	- `equidistant` (false): evenly spaced rings.
	`value:` (a block on models answering a number; not a parameter) replaces the number of neighbors.
3. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls.
"
Class {
	#name : 'LmConcentricLayout',
	#superclass : 'LmCircleLayout',
	#instVars : [
		'ringGap',
		'levelWidth',
		'equidistant',
		'valueBlock'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmConcentricLayout class >> description [

	^ 'Puts the nodes on rings around a center, ranked by their number of neighbors (or a value): the highest in the middle, lower values on outer rings; each ring takes the values within the level width of its first one.'
]

{ #category : 'examples' }
LmConcentricLayout class >> exampleHubs [
	"Inspect the layout of the ten Collection classes and their superclass edges on concentric rings: the classes with the most neighbors in the middle."

	<example>
	^ self smallTreeSample graph computeLayout inspect
]

{ #category : 'instances' }
LmConcentricLayout class >> instanceEquidistant [
	"Concentric rings evenly spaced, one value per ring."

	<sampleInstance>
	^ self new
		  levelWidth: 1;
		  equidistant: true;
		  yourself
]

{ #category : 'describing' }
LmConcentricLayout class >> layoutName [

	^ 'Concentric'
]

{ #category : 'describing' }
LmConcentricLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #ringGap)
		label: 'Ring gap';
		default: 20;
		minimum: 0;
		help: 'Space between the nodes of two neighbor rings.'.
	self valueParametersOn: aBuilder.
	(aBuilder boolean: #equidistant)
		label: 'Equidistant';
		default: false;
		help:
			'Space the rings evenly, so that values read as distances from the center; otherwise each ring is as close to the previous one as its nodes allow.'
]

{ #category : 'samples' }
LmConcentricLayout class >> sampleHubs [

	<layoutSample>
	^ self newSample
		  name: 'Hubs';
		  description: 'Two hubs linked to many nodes and to each other: the most linked nodes go to the inner rings.';
		  edges:
			  #( #( #hub #a ) #( #hub #b ) #( #hub #c ) #( #hub #d ) #( #hub #e ) #( #hub #f ) #( #hub #g ) #( #hub #core ) #( #core #h )
			     #( #core #i ) #( #core #j ) #( #core #k ) #( #a #b ) #( #h #i ) );
		  yourself
]

{ #category : 'describing' }
LmConcentricLayout class >> valueParametersOn: aBuilder [
	"Describe how values make rings."

	(aBuilder number: #levelWidth)
		label: 'Level width';
		default: 0;
		minimum: 0;
		help: 'Range of values one ring takes, from the value of its first node down; 0 for a quarter of the largest value.'
]

{ #category : 'accessing' }
LmConcentricLayout >> equidistant [

	^ equidistant
]

{ #category : 'accessing' }
LmConcentricLayout >> equidistant: aBoolean [

	equidistant := aBoolean
]

{ #category : 'private' }
LmConcentricLayout >> halfDiagonalOf: aLevel [
	"Answer how far the nodes of aLevel reach from their centers, at most."

	^ aLevel nodes inject: 0 into: [ :max :each | max max: (aLevel extentOf: each) r / 2 ]
]

{ #category : 'initialization' }
LmConcentricLayout >> initialize [

	super initialize.
	ringGap := 20.
	levelWidth := 0.
	equidistant := false
]

{ #category : 'accessing' }
LmConcentricLayout >> levelWidth [

	^ levelWidth
]

{ #category : 'accessing' }
LmConcentricLayout >> levelWidth: aNumber [

	levelWidth := aNumber
]

{ #category : 'private' }
LmConcentricLayout >> levelWidthFor: aCollectionOfValues [
	"Answer the range of values a ring takes: my level width, or, when it is 0, a quarter of the largest value."

	levelWidth > 0 ifTrue: [ ^ levelWidth ].
	^ (aCollectionOfValues inject: 0 into: [ :max :each | max max: each ]) / 4
]

{ #category : 'placing' }
LmConcentricLayout >> place: aLevel [
	"Put the rings of aLevel around 0 @ 0, from the highest values in the middle outward."

	| placement rings radii |
	placement := LmPlacement on: aLevel.
	aLevel isEmpty ifTrue: [ ^ placement ].
	rings := (self ringsOf: aLevel) collect: [ :each | aLevel restrictedTo: each ].
	radii := self radiiOf: rings.
	rings with: radii do: [ :ring :radius | self placeRingOf: ring in: placement atLeast: radius ].
	^ placement
]

{ #category : 'private' }
LmConcentricLayout >> radiiOf: aCollectionOfLevels [
	"Answer the radius of each ring: the first one as small as its nodes allow, each next one as small as its nodes allow and at least ringGap beyond the previous one, its nodes and theirs included; with equidistant, then evenly spaced by the largest step."

	| radii previousRadius previousReach step |
	radii := OrderedCollection new.
	previousRadius := nil.
	previousReach := 0.
	aCollectionOfLevels do: [ :ring |
		| reach radius |
		reach := self halfDiagonalOf: ring.
		radius := previousRadius
			          ifNil: [ self radiusFor: ring ]
			          ifNotNil: [ self radiusFor: ring atLeast: previousRadius + previousReach + ringGap + reach ].
		radii add: radius.
		previousRadius := radius.
		previousReach := reach ].
	(equidistant and: [ radii size > 2 ]) ifFalse: [ ^ radii ].
	step := (2 to: radii size) inject: 0 into: [ :max :index | max max: (radii at: index) - (radii at: index - 1) ].
	^ (1 to: radii size) collect: [ :index | radii first + (index - 1 * step) ]
]

{ #category : 'accessing' }
LmConcentricLayout >> ringGap [

	^ ringGap
]

{ #category : 'accessing' }
LmConcentricLayout >> ringGap: aNumber [

	ringGap := aNumber
]

{ #category : 'private' }
LmConcentricLayout >> ringsOf: aLevel [
	"Answer the nodes of aLevel by ring, from the middle out: sorted by decreasing value, ties in level order, a ring starting at the first node levelWidth or more below the first value of the current ring."

	| values width sorted rings ring first |
	values := self valuesOf: aLevel.
	width := self levelWidthFor: values values.
	sorted := aLevel nodes asArray sort: [ :a :b | (values at: a) >= (values at: b) ].
	rings := OrderedCollection new.
	ring := nil.
	first := 0.
	sorted do: [ :each |
		(ring isNil or: [ first - (values at: each) >= width and: [ width > 0 ] ]) ifTrue: [
			ring := OrderedCollection new.
			rings add: ring.
			first := values at: each ].
		ring add: each ].
	^ rings
]

{ #category : 'accessing' }
LmConcentricLayout >> value: aBlock [
	"Rank nodes by what aBlock answers for their model instead of their number of neighbors."

	valueBlock := aBlock
]

{ #category : 'private' }
LmConcentricLayout >> valuesOf: aLevel [

	| values |
	values := IdentityDictionary new.
	aLevel nodes do: [ :each |
		values at: each put: (valueBlock ifNil: [ (aLevel neighborsOf: each) size ] ifNotNil: [ valueBlock value: each model ]) ].
	^ values
]
