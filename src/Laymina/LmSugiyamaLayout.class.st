"
I draw directed edges downward, layer after layer, the way dot does (the Sugiyama framework). Four phases run in order, each one an object I hold and that can be replaced: a cycle remover reverses edges closing cycles, a layerer puts nodes in layers, a crossing reducer reorders each layer, and a coordinate assigner gives centers. Edges spanning several layers go through a dummy vertex per crossed layer; I give their centers as waypoints, which `LmPolylineRouter` follows. Each connected component is laid out alone, then packed. See `LmLayout` for what all layouts share.

## Examples

```
LmSugiyamaLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleSugiyama
```

## Design Rationale

- Phases are separate objects so that better algorithms (network simplex layering, Brandes-Koepf coordinates) can replace the v1 ones without touching me: `LmDepthFirstCycleRemover`, `LmLongestPathLayerer`, `LmBarycenterCrossingReducer` and `LmSimpleCoordinateAssigner`.
- A reversed edge is laid out pointing down but its waypoints are given from its real source to its real target.
- Compound nodes are opaque boxes in v1: an edge into a cluster is not laid out by me.

## Usage

Created by users (`LmSugiyamaLayout new layerGap: 30`), used as any `LmLayout`; phases are set with `cycleRemover:`, `layerer:`, `crossingReducer:` and `coordinateAssigner:`.
"
Class {
	#name : 'LmSugiyamaLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'layerGap',
		'nodeGap',
		'sweeps',
		'cycleRemover',
		'layerer',
		'crossingReducer',
		'coordinateAssigner'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmSugiyamaLayout class >> description [

	^ 'Draws directed edges downward, layer after layer, as dot does: cycles are broken, nodes are put in layers, layers are reordered to reduce crossings, then nodes get their coordinates. Long edges bend through one point per crossed layer.'
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceCompact [

	<sampleInstance>
	^ self new
		  layerGap: 25;
		  nodeGap: 10;
		  yourself
]

{ #category : 'describing' }
LmSugiyamaLayout class >> layoutName [

	^ 'Layered (Sugiyama)'
]

{ #category : 'describing' }
LmSugiyamaLayout class >> parameters [

	^ super parameters , {
		  ((LmParameter number: #layerGap)
			   label: 'Layer gap';
			   default: 40;
			   minimum: 0;
			   help: 'Space between two layers.';
			   yourself).
		  ((LmParameter number: #nodeGap)
			   label: 'Node gap';
			   default: 20;
			   minimum: 0;
			   help: 'Smallest space between two neighbors of a layer, edge bends included.';
			   yourself).
		  ((LmParameter number: #sweeps)
			   label: 'Sweeps';
			   default: 8;
			   minimum: 0;
			   help: 'Number of down and up passes reordering the layers to reduce edge crossings.';
			   yourself) }
]

{ #category : 'private' }
LmSugiyamaLayout >> bendsOf: anEdge in: aLayering mapping: aMapping [
	"Answer the dummy vertices anEdge goes through, from its source to its target."

	| connection chain bends |
	connection := aMapping at: anEdge source -> anEdge target ifAbsent: [ aMapping at: anEdge target -> anEdge source ].
	chain := aLayering chainOf: connection.
	bends := chain copyFrom: 2 to: chain size - 1.
	^ connection key == anEdge source
		  ifTrue: [ bends ]
		  ifFalse: [ bends reversed ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> coordinateAssigner [

	^ coordinateAssigner
]

{ #category : 'accessing' }
LmSugiyamaLayout >> coordinateAssigner: aPhase [
	"aPhase answers centersOf: aLayering nodeGap: aNumber layerGap: aNumber."

	coordinateAssigner := aPhase
]

{ #category : 'accessing' }
LmSugiyamaLayout >> crossingReducer [

	^ crossingReducer
]

{ #category : 'accessing' }
LmSugiyamaLayout >> crossingReducer: aPhase [
	"aPhase understands reduce: aLayering sweeps: anInteger."

	crossingReducer := aPhase
]

{ #category : 'accessing' }
LmSugiyamaLayout >> cycleRemover [

	^ cycleRemover
]

{ #category : 'accessing' }
LmSugiyamaLayout >> cycleRemover: aPhase [
	"aPhase answers acyclicConnectionsOf: aLevel."

	cycleRemover := aPhase
]

{ #category : 'initialization' }
LmSugiyamaLayout >> initialize [

	super initialize.
	cycleRemover := LmDepthFirstCycleRemover new.
	layerer := LmLongestPathLayerer new.
	crossingReducer := LmBarycenterCrossingReducer new.
	coordinateAssigner := LmSimpleCoordinateAssigner new
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerGap [

	^ layerGap
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerGap: aNumber [

	layerGap := aNumber
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerer [

	^ layerer
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerer: aPhase [
	"aPhase answers layersOf: aLevel connections: acyclicConnections."

	layerer := aPhase
]

{ #category : 'accessing' }
LmSugiyamaLayout >> nodeGap [

	^ nodeGap
]

{ #category : 'accessing' }
LmSugiyamaLayout >> nodeGap: aNumber [

	nodeGap := aNumber
]

{ #category : 'placing' }
LmSugiyamaLayout >> place: aLevel [
	"Each connected component is laid out alone, then they are put side by side."

	^ LmComponentPacker new place: aLevel componentsWith: [ :each | self placeComponent: each ]
]

{ #category : 'private' }
LmSugiyamaLayout >> placeComponent: aLevel [

	| mapping acyclic layering centers placement |
	mapping := cycleRemover acyclicConnectionsOf: aLevel.
	acyclic := (aLevel connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	layering := LmLayering level: aLevel layers: (layerer layersOf: aLevel connections: acyclic) connections: acyclic.
	crossingReducer reduce: layering sweeps: sweeps.
	centers := coordinateAssigner centersOf: layering nodeGap: nodeGap layerGap: layerGap.
	placement := LmPlacement on: aLevel.
	aLevel nodes do: [ :each | placement centerAt: each put: (centers at: each) ].
	aLevel edges do: [ :each |
		each isLoop ifFalse: [
			| points |
			points := (self bendsOf: each in: layering mapping: mapping) collect: [ :vertex | centers at: vertex ].
			points ifNotEmpty: [ placement waypointsAt: each put: points ] ] ].
	^ placement
]

{ #category : 'accessing' }
LmSugiyamaLayout >> sweeps [

	^ sweeps
]

{ #category : 'accessing' }
LmSugiyamaLayout >> sweeps: anInteger [

	sweeps := anInteger
]
