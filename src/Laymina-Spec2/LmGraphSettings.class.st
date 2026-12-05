"
I am what a user can tune on a whole `LmGraph` besides its layout: the router drawing its edges (`routing`, named after each `LmRouter` subclass: #straight, #polyline), where its parallel edges meet their nodes (`parallelEnds`: #clipped, #shared, #spread), the `padding` around its top-level nodes, and the `edgeWeight` and `edgeMinimumLength` of all its edges at once. Like a layout class, I describe these settings with `parametersOn:`, so the editors of an `LmParameterFormBuilder` edit them.

```
   LmGraph                       LmGraphSettings            Graph row of the studio
   +---------------------+       +------------------+       +------------------------+
   | router  ------------+------>| routing          |<----->| Edge routing    [v]    |
   |   parallelEnds -----+------>| parallelEnds     |<----->| Parallel edge ends [v] |
   | padding ------------+------>| padding          |<----->| Padding         [0]    |
   | edges (weight, min  |------>| edgeWeight,      |<----->| Edge weight     [1]    |
   |  length, each)      |       | edgeMinimumLength|       | Edge min length [1]    |
   +---------------------+       +------------------+       +------------------------+
   a new router (routing:) copies loop and parallel-edge settings from the old one
```

## Examples

```
LmGraphSettings exampleSugiyamaSample
```

## Design Rationale

- **An adapter, not a change of the graph.** Editors read and write through a getter and a setter named by the parameter (`LmParameter>>valueIn:`, `value:in:`). The graph has no accessors for a router name or for the values of all its edges, and needs none: I translate, so the core stays as it is.
- **Routers by name.** A choice parameter chooses among symbols, so I name each subclass of `LmRouter` after its class (`routingNameOf:`): a new router is offered without changing me.
- **One value for all edges.** Weight and minimum length belong to each `LmEdge`; a form edits them for the whole graph. I answer the value of the first edge, or that of a new edge when there is none.

## Usage

1. `LmLayoutStudioPresenter>>newGraphRow` asks `editorsOn:instantiatedBy:` for the editors of the settings of its sample graph and shows them in the Graph row of its table.
2. `on:` creates me for a graph. I keep nothing but the graph, so I can be dropped and created again at will.

## Invariants and Assumptions

- The ranges I describe are those `LmEdge` checks (a weight of 0 or more, a minimum length of 1 or more), so an editor only sets values the edges accept.
"
Class {
	#name : 'LmGraphSettings',
	#superclass : 'Object',
	#instVars : [
		'graph'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'instance creation' }
LmGraphSettings class >> editorsOn: aGraph [
	"Answer one standalone editor per setting of aGraph."

	^ self editorsOn: aGraph instantiatedBy: [ :each | each new ]
]

{ #category : 'instance creation' }
LmGraphSettings class >> editorsOn: aGraph instantiatedBy: aBlock [
	"Answer one editor per setting of aGraph; aBlock answers a new presenter of the editor class it receives, so that an owner can instantiate it."

	| builder |
	builder := LmParameterFormBuilder new.
	self parametersOn: builder.
	^ builder editorsOn: (self on: aGraph) instantiatedBy: aBlock
]

{ #category : 'examples' }
LmGraphSettings class >> exampleSugiyamaSample [
	"Open the editors of the settings of the small sample of the layered layout: its edge routing is polyline."

	<example>
	^ (LmParameterGroupPresenter title: 'Graph' editors: (self editorsOn: self instanceSugiyamaSample graph)) open
]

{ #category : 'instances' }
LmGraphSettings class >> instanceSugiyamaSample [
	"The settings of the small sample of the layered layout, whose edges bend through the layers."

	<sampleInstance>
	^ self on: LmSugiyamaLayout sampleNotATree graph
]

{ #category : 'instance creation' }
LmGraphSettings class >> on: aGraph [

	^ self new setGraph: aGraph
]

{ #category : 'describing' }
LmGraphSettings class >> parameterOf: aSelector [
	"Answer the parameter described for aSelector."

	| builder |
	builder := LmParameterBuilder new.
	self parametersOn: builder.
	^ builder parameters detect: [ :each | each selector = aSelector ]
]

{ #category : 'describing' }
LmGraphSettings class >> parametersOn: aBuilder [
	"Describe to aBuilder what a user can tune on a whole graph, as a layout class describes its parameters."

	(aBuilder choice: #routing)
		label: 'Edge routing';
		default: #straight;
		choices: self routingNames;
		help:
			'How edges are drawn: straight between their nodes, as polylines through the bends a layout gives long edges (layered layouts), or as smooth curves through those bends (spline).'.
	(aBuilder choice: #parallelEnds)
		label: 'Parallel edge ends';
		default: #clipped;
		choices: #( #clipped #shared #spread );
		help:
			'Where edges joining the same two nodes meet their nodes: clipped (each bends through its own middle point, its ends close to the others), shared (all start at one point and end at one point, spread only in the middle) or spread (straight and side by side, each with its own ends).'.
	(aBuilder choice: #loopStyle)
		label: 'Loop style';
		default: #corner;
		choices: #( #corner #side );
		help:
			'How an edge from a node to itself is drawn: corner (as dot, leaving one border and coming back on the next one around a corner, so the arrowhead stands apart from the start) or side (leaving and reaching the same border).'.
	(aBuilder number: #padding)
		label: 'Padding';
		default: 0;
		minimum: 0;
		help: 'Room left around the top-level nodes.'.
	(aBuilder number: #edgeWeight)
		label: 'Edge weight';
		default: 1;
		minimum: 0;
		help: 'Weight of every edge: how hard a layered layout keeps it short and straight; 0 means that it does not matter.'.
	(aBuilder number: #edgeMinimumLength)
		label: 'Edge minimum length';
		default: 1;
		minimum: 1;
		help: 'Minimum length of every edge: how many layers it crosses at least in a layered layout.'
]

{ #category : 'routing' }
LmGraphSettings class >> routerClassNamed: aSymbol [

	^ LmRouter allSubclasses detect: [ :each | (self routingNameOf: each) = aSymbol ]
]

{ #category : 'routing' }
LmGraphSettings class >> routingNameOf: aRouterClass [
	"Answer the name of aRouterClass in my choices: #polyline for LmPolylineRouter."

	^ ((aRouterClass name allButFirst: 'Lm' size) allButLast: 'Router' size) uncapitalized asSymbol
]

{ #category : 'routing' }
LmGraphSettings class >> routingNames [
	"Answer the names of the routers a graph can take, one per router class."

	^ LmRouter allSubclasses collect: [ :each | self routingNameOf: each ] as: Array
]

{ #category : 'accessing' }
LmGraphSettings >> edgeMinimumLength [
	"Answer the minimum length of the edges of my graph, that of a new edge when it has none."

	^ graph edges ifEmpty: [ 1 ] ifNotEmpty: [ :edges | edges first minimumLength ]
]

{ #category : 'accessing' }
LmGraphSettings >> edgeMinimumLength: anInteger [
	"Give every edge of my graph the minimum length anInteger."

	graph edges do: [ :each | each minimumLength: anInteger ]
]

{ #category : 'accessing' }
LmGraphSettings >> edgeWeight [
	"Answer the weight of the edges of my graph, that of a new edge when it has none."

	^ graph edges ifEmpty: [ 1 ] ifNotEmpty: [ :edges | edges first weight ]
]

{ #category : 'accessing' }
LmGraphSettings >> edgeWeight: anInteger [
	"Give every edge of my graph the weight anInteger."

	graph edges do: [ :each | each weight: anInteger ]
]

{ #category : 'accessing' }
LmGraphSettings >> graph [

	^ graph
]

{ #category : 'accessing' }
LmGraphSettings >> loopStyle [
	"Answer how loops are drawn (see LmRouter>>loopStyle:)."

	^ graph router loopStyle
]

{ #category : 'accessing' }
LmGraphSettings >> loopStyle: aSymbol [

	graph router loopStyle: aSymbol
]

{ #category : 'accessing' }
LmGraphSettings >> padding [

	^ graph padding
]

{ #category : 'accessing' }
LmGraphSettings >> padding: aNumber [

	graph padding: aNumber
]

{ #category : 'accessing' }
LmGraphSettings >> parallelEnds [
	"Answer where the edges joining the same two nodes meet their nodes (see LmRouter>>parallelEnds:)."

	^ graph router parallelEnds
]

{ #category : 'accessing' }
LmGraphSettings >> parallelEnds: aSymbol [

	graph router parallelEnds: aSymbol
]

{ #category : 'accessing' }
LmGraphSettings >> routing [
	"Answer the name of the router of my graph."

	^ self class routingNameOf: graph router class
]

{ #category : 'accessing' }
LmGraphSettings >> routing: aSymbol [
	"Give my graph a new router of the class named aSymbol, which draws parallel edges and loops as the router it replaces."

	| router |
	router := (self class routerClassNamed: aSymbol) new.
	router copySettingsFrom: graph router.
	graph router: router
]

{ #category : 'initialization' }
LmGraphSettings >> setGraph: aGraph [

	graph := aGraph
]
