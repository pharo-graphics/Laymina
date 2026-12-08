"
I scatter the nodes of a level at random in a square sized for their number and size. A drawing of mine shows nothing by itself: I am the default start of `LmForceLayout` (its `initialLayout`), and a baseline to compare other layouts with. See `LmLayout` for what all layouts share.

```
   +------------------+     a square sized for the number
   |  c        a      |     and size of the nodes; the
   |      e           |     default start of LmForceLayout
   |  b          d    |
   +------------------+
```

## Examples

```
LmRandomLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleForce
```

## Design Rationale

- **Deterministic by default.** Each `place:` starts a generator seeded with `seed`, so the same level and parameters always give the same placement. `random:` gives a generator of the user's, and placements then change from one run to the next.
- **The density does not depend on the size of the level.** The side of the square grows with the square root of the number of nodes, so a force simulation starting from me needs about the same number of steps whatever the size of the graph.
- **A layout, not a hidden step of the force layout.** Making the start of a simulation a layout lets a user start it from any other layout (a circle, a grid), which Roassal calls the initial layout.
- Edges are ignored: nodes may overlap.

## Usage

1. `LmForceLayout` creates me as the default of its `initialLayout` parameter and sends me `place:` once per connected component it simulates. Users may also give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `spacing` (40): room added around each node when sizing the square.
	- `seed` (42): seed of the positions.
3. I keep no state between two calls of `place:`, unless `random:` gave me a generator, which then advances.

## Implementation Notes

The side of the square is √n × (`spacing` + twice the mean node diagonal), at least 1 (`sideFor:`); each center is a uniform point of it, x drawn before y, nodes in level order.
"
Class {
	#name : 'LmRandomLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'spacing',
		'seed',
		'randomSource'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmRandomLayout class >> description [

	^ 'Scatters the nodes at random in a square sized for their number and size. The same seed gives the same drawing. Mostly the start of a force layout.'
]

{ #category : 'instances' }
LmRandomLayout class >> instanceSparse [
	"A random layout leaving 150 around each node, seeded with 7."

	<sampleInstance>
	^ self new
		  spacing: 150;
		  seed: 7;
		  yourself
]

{ #category : 'describing' }
LmRandomLayout class >> layoutName [

	^ 'Random'
]

{ #category : 'describing' }
LmRandomLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #spacing)
		label: 'Spacing';
		default: 40;
		minimum: 0;
		help: 'Room added around each node when sizing the square: the larger, the sparser.'.
	(aBuilder number: #seed)
		label: 'Seed';
		default: 42;
		minimum: 0;
		help: 'Seed of the random positions: the same seed gives the same layout.'
]

{ #category : 'describing' }
LmRandomLayout class >> usesEdges [

	^ false
]

{ #category : 'initialization' }
LmRandomLayout >> initialize [

	super initialize.
	spacing := 40.
	seed := 42.
	randomSource := [ Random seed: seed ]
]

{ #category : 'private' }
LmRandomLayout >> newRandom [
	"Answer the generator of one placement."

	^ randomSource value
]

{ #category : 'placing' }
LmRandomLayout >> place: aLevel [
	"Put the center of each node at a random point of a square whose side grows with the square root of the number of nodes, the spacing and the mean node diagonal."

	| placement random side |
	placement := LmPlacement on: aLevel.
	random := self newRandom.
	side := self sideFor: aLevel.
	aLevel nodes do: [ :each | placement centerAt: each put: random next * side @ (random next * side) ].
	^ placement
]

{ #category : 'accessing' }
LmRandomLayout >> random: aRandom [
	"Use aRandom instead of a generator seeded with my seed; placements then differ from one run to the next."

	randomSource := [ aRandom ]
]

{ #category : 'randomness' }
LmRandomLayout >> reseed [
	"Take the next seed: the next placement is another one."

	seed := seed + 1
]

{ #category : 'accessing' }
LmRandomLayout >> seed [

	^ seed
]

{ #category : 'accessing' }
LmRandomLayout >> seed: anInteger [

	seed := anInteger
]

{ #category : 'private' }
LmRandomLayout >> sideFor: aLevel [
	"Answer the side of the square holding the centers: about the room of a node and its spacing, times the square root of the number of nodes, so that the density stays the same whatever the size of the level."

	| meanDiagonal |
	aLevel isEmpty ifTrue: [ ^ 1 ].
	meanDiagonal := (aLevel nodes inject: 0 into: [ :sum :each | sum + (aLevel extentOf: each) r ]) / aLevel size.
	^ aLevel size sqrt * (spacing + (meanDiagonal * 2)) max: 1
]

{ #category : 'accessing' }
LmRandomLayout >> spacing [

	^ spacing
]

{ #category : 'accessing' }
LmRandomLayout >> spacing: aNumber [

	spacing := aNumber
]
