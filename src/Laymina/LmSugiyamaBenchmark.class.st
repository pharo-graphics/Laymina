"
I measure how long `LmSugiyamaLayout` takes on a random graph, phase by phase, so that work on its speed can be measured: I build the same graph for the same seed (`graph`) and answer the milliseconds of each phase and of a whole computation (`phaseTimes`).

## Examples

```
LmSugiyamaBenchmark exampleSmall
```

## Design Rationale

- **A uniform random acyclic graph** (each edge from a smaller to a larger number, no parallel edges): a hard case for a layered layout, since edges span many layers and bring many dummy vertices. It is the graph of the target of the backlog (E21: 2,000 nodes and 5,000 edges in under a second), not a typical one.
- **Phases timed one by one** with the phases of my layout (`cycleRemover`, `effectiveLayerer`, `crossingReducer`, `coordinateAssigner`) on the whole level, then a whole computation on a fresh graph (`#total`, packing and routing included): the phases tell where the time goes, the total what a user waits.
- **Not a test**: tests check me on small graphs; running me on large ones takes minutes today and is done by hand.

## Usage

1. A developer creates me with `nodes:edges:seed:`, may give me another layered layout (`layout:`), then asks `phaseTimes`.
2. I keep only my settings; the graph is rebuilt for each measure.

## Implementation Notes

Measured on 2026-11-30, in milliseconds, default phases: 200 nodes and 500 edges, layering 176, crossing reduction 469, total 709; 400 nodes and 1000 edges, layering 3002, crossing reduction 1044, total 4387; with longest path layering instead, layering 1, total 1910. Network simplex recomputes every cut value after each exchange (`LmNetworkSimplexRun>>computeTree`), which makes it about cubic.
"
Class {
	#name : 'LmSugiyamaBenchmark',
	#superclass : 'Object',
	#instVars : [
		'nodeCount',
		'edgeCount',
		'seed',
		'layout'
	],
	#category : 'Laymina-Benchmarks',
	#package : 'Laymina',
	#tag : 'Benchmarks'
}

{ #category : 'examples' }
LmSugiyamaBenchmark class >> exampleSmall [
	"Inspect the milliseconds of each phase on 200 nodes and 500 edges."

	<example>
	^ self instanceSmall phaseTimes inspect
]

{ #category : 'instances' }
LmSugiyamaBenchmark class >> instanceSmall [
	"A benchmark on 200 nodes and 500 edges: about 0.7 seconds on 2026-11-30."

	<sampleInstance>
	^ self nodes: 200 edges: 500 seed: 42
]

{ #category : 'instances' }
LmSugiyamaBenchmark class >> instanceTarget [
	"The benchmark of the backlog (E21): 2,000 nodes and 5,000 edges, to be laid out in under a second. Several minutes on 2026-11-30."

	<sampleInstance>
	^ self nodes: 2000 edges: 5000 seed: 42
]

{ #category : 'instance creation' }
LmSugiyamaBenchmark class >> nodes: aNodeCount edges: anEdgeCount seed: anInteger [
	"Answer a benchmark of the default layered layout on a random graph of aNodeCount nodes and anEdgeCount edges, drawn from anInteger."

	^ self new setNodes: aNodeCount edges: anEdgeCount seed: anInteger
]

{ #category : 'building' }
LmSugiyamaBenchmark >> graph [
	"Answer a new random graph of my numbers of nodes (the numbers 1 to nodeCount, 30 @ 20 each) and edges, the same for the same seed: each edge joins two distinct nodes not joined yet, from the smaller number to the larger, so the graph is acyclic."

	| random graph pairs |
	random := Random seed: seed.
	graph := LmGraph new.
	graph nodes: (1 to: nodeCount) extent: [ :each | 30 @ 20 ].
	pairs := OrderedCollection new.
	[ pairs size < edgeCount ] whileTrue: [
		| a b pair |
		a := random nextInteger: nodeCount.
		b := random nextInteger: nodeCount.
		pair := (a min: b) -> (a max: b).
		(a ~= b and: [ (pairs includes: pair) not ]) ifTrue: [ pairs add: pair ] ].
	pairs do: [ :each | graph addEdgeFromModel: each key toModel: each value ].
	^ graph
]

{ #category : 'accessing' }
LmSugiyamaBenchmark >> layout [

	^ layout
]

{ #category : 'accessing' }
LmSugiyamaBenchmark >> layout: aSugiyamaLayout [

	layout := aSugiyamaLayout
]

{ #category : 'running' }
LmSugiyamaBenchmark >> phaseTimes [
	"Answer the milliseconds each phase of my layout takes on my graph, laid out as one component, then the time of a whole computation (routing included) on a fresh graph, as #total."

	| times level mapping acyclic layers layering |
	times := OrderedDictionary new.
	level := LmLevel childrenOf: self graph.
	mapping := self time: #cycleRemoval in: times of: [ layout cycleRemover acyclicConnectionsOf: level ].
	acyclic := (level connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	layers := self time: #layering in: times of: [ layout effectiveLayerer layersOf: level connections: acyclic ].
	layering := self time: #dummies in: times of: [ LmLayering level: level layers: layers connections: acyclic ].
	self time: #crossingReduction in: times of: [ layout crossingReducer reduce: layering sweeps: layout sweeps ].
	self
		time: #coordinateAssignment
		in: times
		of: [ layout coordinateAssigner centersOf: layering nodeGap: layout nodeGap layerGap: layout layerGap ].
	self time: #total in: times of: [
		| graph |
		graph := self graph.
		graph layout: layout.
		graph computeLayout ].
	^ times
]

{ #category : 'initialization' }
LmSugiyamaBenchmark >> setNodes: aNodeCount edges: anEdgeCount seed: anInteger [

	nodeCount := aNodeCount.
	edgeCount := anEdgeCount.
	seed := anInteger.
	layout := LmSugiyamaLayout new
]

{ #category : 'private' }
LmSugiyamaBenchmark >> time: aSymbol in: aDictionary of: aBlock [
	"Run aBlock, put its time in milliseconds at aSymbol in aDictionary, and answer its value."

	| start value |
	start := Time millisecondClockValue.
	value := aBlock value.
	aDictionary at: aSymbol put: Time millisecondClockValue - start.
	^ value
]
