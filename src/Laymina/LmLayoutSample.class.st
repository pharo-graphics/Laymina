"
I represent a sample graph for a layout: the graph written as literals (node models, their extents, edges as pairs of models, boxes holding children), the layout class that lays it out, and the parameters of that layout the sample illustrates. I depend on no class or package of the image: the classes in my samples are only names.

A sample is answered by a class-side method of a layout class marked `<layoutSample>`; `LmLayout class>>#samples` collects them, and `LmLayoutSample>>#graph` builds a new `LmGraph` with a new layout set with my parameters each time.

```
LmLayoutSample exampleCompactLayers
```

## Design Rationale

- Samples are data, not image queries: the drawing of a sample is the same in every image, and a sample can be chosen to show a parameter at its best.
- A sample records the parameters it illustrates (`parameters:`), as selector -> value associations, so that two samples can show the same graph with a parameter off and on (`LmSugiyamaLayout class>>#sampleLongEdge` and `#sampleCompactLayers`).
- A sample method uses `self newSample`, so that a sample defined in a superclass is laid out by the subclass inheriting it.
- A layout class shows its own samples and those of its superclasses below `LmLayout`; a class with none of its own shows the general samples of `LmLayout` (boxes without edges, nested boxes).

## Usage

1. A layout class answers a new instance from a `<layoutSample>` class method, filled with `name:`, `description:`, `nodes:`, `edges:`, `extents:`, `boxes:`, `parameters:`, `boxLayoutClass:parameters:` and `graphParameters:`.
2. `LmLayoutStudioPresenter>>#layoutClassChosen:` lists the samples of the chosen layout, and `LmLayoutStudioPresenter>>#showSample` asks the chosen one for its `graph` and edits its layout.

Instances are mutable while a sample method fills them, then only read: each `graph` is new, with a new layout, so a graph can be edited without changing the sample. A parameter value that is an object (a router, a nested layout) is shared by the graphs of one instance; sample methods answer a new instance each time.

## Implementation Notes

- When I have no nodes, the nodes are the ends of my edges in the order they come; a pair repeated gives parallel edges, a pair of the same model a loop.
- A node without an extent of its own is as large as its name; a box starts from nothing and grows around its children, padded to leave room for its label.
"
Class {
	#name : 'LmLayoutSample',
	#superclass : 'Object',
	#instVars : [
		'name',
		'description',
		'nodes',
		'extents',
		'edges',
		'boxes',
		'layoutClass',
		'parameters',
		'boxLayoutClass',
		'boxParameters',
		'graphParameters',
		'nodeExtent'
	],
	#category : 'Laymina-Samples',
	#package : 'Laymina',
	#tag : 'Samples'
}

{ #category : 'examples' }
LmLayoutSample class >> exampleCompactLayers [
	"Inspect the graph of the compact-layers sample, laid out with the parameters it illustrates."

	<example>
	^ self instanceCompactLayers graph computeLayout inspect
]

{ #category : 'instances' }
LmLayoutSample class >> instanceCompactLayers [
	"A sample of a layered layout with compacted layers: a tall node would push its whole layer down."

	<sampleInstance>
	^ self new
		  name: 'Tall node, layers compacted';
		  edges: #( #( #a #c ) #( #b #d ) #( #c #e ) #( #d #e ) #( #a #e ) );
		  extents: #( #( #b 30 120 ) );
		  layoutClass: LmSugiyamaLayout;
		  parameters: { (#compactsLayers -> true) };
		  yourself
]

{ #category : 'accessing' }
LmLayoutSample >> boxLayoutClass: aClass parameters: aCollection [
	"Lay out the content of every box with a new instance of aClass, set as aCollection of selector -> value associations says."

	boxLayoutClass := aClass.
	boxParameters := aCollection
]

{ #category : 'accessing' }
LmLayoutSample >> boxes: aCollection [
	"Nest nodes in top-level boxes, each as box model -> the models of its children."

	aCollection do: [ :each | boxes at: each key put: each value ]
]

{ #category : 'accessing' }
LmLayoutSample >> description [

	^ description
]

{ #category : 'accessing' }
LmLayoutSample >> description: aString [

	description := aString
]

{ #category : 'accessing' }
LmLayoutSample >> edges [

	^ edges
]

{ #category : 'accessing' }
LmLayoutSample >> edges: aCollection [
	"Set the edges, each a pair of node models (source and target); a pair repeated gives parallel edges, a pair of the same model a loop."

	edges := aCollection
]

{ #category : 'private' }
LmLayoutSample >> extentOf: aModel [
	"Answer the extent of the node of aModel: its own one, my node extent, or the extent of its name; a box grows from nothing around its children."

	(boxes includesKey: aModel) ifTrue: [ ^ 0 @ 0 ].
	^ extents at: aModel ifAbsent: [ nodeExtent ifNil: [ aModel asString size * 7 + 12 @ 22 ] ]
]

{ #category : 'accessing' }
LmLayoutSample >> extents: aCollection [
	"Give some nodes an extent of their own, each as #( model width height ); the others are as large as their name."

	aCollection do: [ :each | extents at: each first put: each second @ each third ]
]

{ #category : 'building' }
LmLayoutSample >> graph [
	"Answer a new graph of my nodes, boxes and edges, laid out with my layout."

	| graph |
	graph := LmGraph new.
	graph nodes: self nodeModels extent: [ :each | self extentOf: each ] children: [ :each | boxes at: each ifAbsent: [ #(  ) ] ].
	edges do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	self setBoxesOf: graph.
	graph layout: self layout.
	self set: graphParameters on: graph.
	^ graph
]

{ #category : 'accessing' }
LmLayoutSample >> graphParameters: aCollection [
	"Set the settings of the whole graph, as selector -> value associations sent to the graph (#router -> LmPolylineRouter new)."

	graphParameters := aCollection
]

{ #category : 'initialization' }
LmLayoutSample >> initialize [

	super initialize.
	name := ''.
	description := ''.
	nodes := #(  ).
	extents := Dictionary new.
	edges := #(  ).
	boxes := Dictionary new.
	parameters := #(  ).
	boxParameters := #(  ).
	graphParameters := #(  )
]

{ #category : 'building' }
LmLayoutSample >> layout [
	"Answer a new layout of my layout class, set with my parameters."

	^ self newLayout: layoutClass with: parameters
]

{ #category : 'accessing' }
LmLayoutSample >> layoutClass [

	^ layoutClass
]

{ #category : 'accessing' }
LmLayoutSample >> layoutClass: aClass [

	layoutClass := aClass
]

{ #category : 'accessing' }
LmLayoutSample >> name [

	^ name
]

{ #category : 'accessing' }
LmLayoutSample >> name: aString [

	name := aString
]

{ #category : 'private' }
LmLayoutSample >> newLayout: aClass with: aCollection [

	| layout |
	layout := aClass new.
	self set: aCollection on: layout.
	^ layout
]

{ #category : 'accessing' }
LmLayoutSample >> nodeCount [
	"Answer how many nodes my graph has, boxes and their children included."

	^ self nodeModels size + (boxes inject: 0 into: [ :sum :each | sum + each size ])
]

{ #category : 'accessing' }
LmLayoutSample >> nodeExtent: aPoint [
	"Give the nodes without an extent of their own aPoint as extent, instead of the extent of their name."

	nodeExtent := aPoint
]

{ #category : 'private' }
LmLayoutSample >> nodeModels [
	"Answer the models of the top-level nodes: my nodes, or when I have none, the ends of my edges in the order they come."

	| models |
	nodes ifNotEmpty: [ ^ nodes ].
	models := OrderedCollection new.
	edges do: [ :each | each do: [ :model | (models includes: model) ifFalse: [ models add: model ] ] ].
	^ models asArray
]

{ #category : 'accessing' }
LmLayoutSample >> nodes [

	^ nodes
]

{ #category : 'accessing' }
LmLayoutSample >> nodes: aCollection [
	"Set the models of the top-level nodes: symbols, strings or numbers, shown by their names."

	nodes := aCollection
]

{ #category : 'accessing' }
LmLayoutSample >> parameters [

	^ parameters
]

{ #category : 'accessing' }
LmLayoutSample >> parameters: aCollection [
	"Set the parameters this sample illustrates, as selector -> value associations sent to the layout (#compactsLayers -> true sends compactsLayers: true)."

	parameters := aCollection
]

{ #category : 'printing' }
LmLayoutSample >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: name;
		nextPut: $)
]

{ #category : 'private' }
LmLayoutSample >> set: aCollection on: anObject [
	"Send anObject each setting of aCollection, selector -> value."

	aCollection do: [ :each | anObject perform: each key asMutator with: each value ]
]

{ #category : 'private' }
LmLayoutSample >> setBoxesOf: aGraph [
	"Pad the boxes of aGraph to leave room for their label, and give each its own layout when I have one for boxes."

	aGraph nodes do: [ :each |
		each isLeaf ifFalse: [
			each padding: 18.
			boxLayoutClass ifNotNil: [ each layout: (self newLayout: boxLayoutClass with: boxParameters) ] ] ]
]
