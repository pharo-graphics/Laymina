"
I lay out a level so that every pair of nodes is about as far apart as the number of edges on a shortest path between them, times a unit length: the energy of Kamada and Kawai, which counts the error of each pair relative to its ideal distance (stress). I minimize it by stress majorization, which needs no randomness and no temperature: paths come out straight, grids as grids, symmetric graphs symmetric. GraphDrawing (JUNG) uses this layout for small graphs; it complements `LmForceLayout`, which scales to larger ones. See `LmLayout` for what all layouts share.

```
   graph distance 1 -> 1 unit, 2 -> 2 units:     a --- b --- c
   each pair as far apart as the shortest              |
   path between them; a path comes out                d
   straight, a grid as a grid               a-c: 2 units, a-d: 2 units
```

## Examples

```
LmStressLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleStress.
LmBlocGraphBuilder exampleStressGrid
```

## Design Rationale

- **Stress majorization rather than Kamada and Kawai's Newton steps.** Each pass moves every node to the weighted mean of the places the others want it at; each move cannot raise the stress, so the result improves monotonically and needs no step size (Gansner, Koren and North). Kamada and Kawai's original method moves one node at a time with Newton-Raphson steps and may oscillate.
- **Deterministic.** The start comes from `initialLayout`, by default an `LmRandomLayout` with its own seed, as for `LmForceLayout`; the passes themselves are deterministic.
- **All pairs.** The ideal distances come from a breadth-first walk from every node, so the cost is quadratic in memory and per pass: a few hundred nodes are fine (400 nodes in about 4 seconds), thousands are not.
- **Components apart.** Distances between components are infinite: each component is laid out alone and an `LmComponentPacker` puts them side by side.
- **Limits.** Nodes are points: their sizes enter only through the unit length, so large nodes may overlap. Edge directions are ignored, and so are loops and parallel edges.

## Usage

1. Users create me (`LmStressLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `initialLayout` (an `LmRandomLayout`): the start positions.
	- `edgeLength` (40): space wanted between the borders of two connected nodes; the unit length is this plus the mean node diagonal.
	- `iterations` (300): largest number of passes.
3. `runOn:` answers an `LmStressRun` on a connected level, for clients that want the stress; `place:` runs one per component. I keep no state between two calls of `place:`.

References: T. Kamada, S. Kawai, An algorithm for drawing general undirected graphs, 1989; E. Gansner, Y. Koren, S. North, Graph drawing by stress majorization, 2004.

## Invariants and Assumptions

- Every node of the level gets a center; components never overlap after packing.
- Two runs with the same graph and parameters give the same positions, as long as the initial layout does.
"
Class {
	#name : 'LmStressLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'edgeLength',
		'iterations',
		'initialLayout'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmStressLayout class >> description [

	^ 'Puts every pair of nodes as far apart as the number of edges between them, as well as it can (stress majorization, the method of Kamada and Kawai solved without randomness). Paths come out straight and symmetric graphs symmetric; good on graphs of up to a few hundred nodes. Each connected component is laid out alone, then the components are put side by side.'
]

{ #category : 'instances' }
LmStressLayout class >> instanceLongEdges [
	"A stress layout wanting 100 between connected nodes, starting from a circle."

	<sampleInstance>
	^ self new
		  edgeLength: 100;
		  initialLayout: LmCircleLayout new;
		  yourself
]

{ #category : 'describing' }
LmStressLayout class >> layoutName [

	^ 'Stress (Kamada-Kawai)'
]

{ #category : 'describing' }
LmStressLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder layout: #initialLayout)
		label: 'Initial layout';
		default: LmRandomLayout new;
		help: 'Gives the start positions: random by default, or another layout to start from.'.
	(aBuilder number: #edgeLength)
		label: 'Edge length';
		default: 40;
		minimum: 0;
		help: 'Space wanted between the borders of two connected nodes; nodes k edges apart are wanted k times as far.'.
	(aBuilder number: #iterations)
		label: 'Iterations';
		default: 300;
		minimum: 0;
		help: 'Largest number of passes over the nodes; the layout stops earlier once the stress no longer changes.'
]

{ #category : 'samples' }
LmStressLayout class >> sampleGrid [

	<layoutSample>
	^ self gridSample
]

{ #category : 'samples' }
LmStressLayout class >> sampleMedium [
	"Answer the classes of Laymina that reference each other."

	^ self sampleOn:
		  (self
			   referenceGraphOf: (self classesReferencingEachOtherIn: 'Laymina' asPackage)
			   sizedBy: [ :each | self labelExtentOf: each ])
]

{ #category : 'samples' }
LmStressLayout class >> sampleNestedBoxes [
	<layoutSample>
	^ self nestedSample
]

{ #category : 'samples' }
LmStressLayout class >> samplePackages [

	<layoutSample>
	^ self packagesSample
]

{ #category : 'samples' }
LmStressLayout class >> sampleRing [

	<layoutSample>
	^ self ringSample
]

{ #category : 'samples' }
LmStressLayout class >> sampleSmall [
	"Answer a ring of twelve numbers with two chords."

	^ self sampleOn: self ringOfTwelve
]

{ #category : 'samples' }
LmStressLayout class >> sampleTwoClusters [

	<layoutSample>
	^ self twoClustersSample
]

{ #category : 'accessing' }
LmStressLayout >> edgeLength [

	^ edgeLength
]

{ #category : 'accessing' }
LmStressLayout >> edgeLength: aNumber [

	edgeLength := aNumber
]

{ #category : 'accessing' }
LmStressLayout >> initialLayout [

	^ initialLayout
]

{ #category : 'accessing' }
LmStressLayout >> initialLayout: aLayout [

	initialLayout := aLayout
]

{ #category : 'initialization' }
LmStressLayout >> initialize [

	super initialize.
	initialLayout := LmRandomLayout new.
	edgeLength := 40.
	iterations := 300
]

{ #category : 'accessing' }
LmStressLayout >> iterations [

	^ iterations
]

{ #category : 'accessing' }
LmStressLayout >> iterations: anInteger [

	iterations := anInteger
]

{ #category : 'placing' }
LmStressLayout >> place: aLevel [
	"Lay out each connected component alone, then put the components side by side."

	^ LmComponentPacker new place: aLevel componentsWith: [ :each |
		  (self runOn: each)
			  run;
			  placement ]
]

{ #category : 'placing' }
LmStressLayout >> runOn: aLevel [
	"Answer a run of the stress majorization of aLevel from the positions of the initial layout; send it run, then placement. aLevel should be connected: place: lays out each component on its own."

	^ LmStressRun new setLayout: self level: aLevel
]
