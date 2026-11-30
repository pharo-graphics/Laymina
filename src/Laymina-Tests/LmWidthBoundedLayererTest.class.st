"
I check that `LmWidthBoundedLayerer` keeps each layer within its maximum width, counting nodes, gaps and the edges passing through, while every edge still goes down by at least its minimum length.
"
Class {
	#name : 'LmWidthBoundedLayererTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmWidthBoundedLayererTest >> graphOf: aCollectionOfModels extent: aPoint edges: anArrayOfPairs [
	"Answer a graph of nodes of extent aPoint for aCollectionOfModels, with an edge per pair (source model, target model)."

	| graph |
	graph := LmGraph new.
	aCollectionOfModels do: [ :each | graph addNode: each extent: aPoint ].
	anArrayOfPairs do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'private' }
LmWidthBoundedLayererTest >> layersOf: aGraph width: aNumber [
	"Answer the layer of the model of each node of aGraph, assumed acyclic, laid out in layers at most aNumber wide with 10 between two nodes."

	| level layers |
	level := LmLevel childrenOf: aGraph.
	layers := (LmWidthBoundedLayerer maximumWidth: aNumber nodeGap: 10) layersOf: level connections: level connections.
	^ aGraph nodes inject: Dictionary new into: [ :result :each |
		  result
			  at: each model put: (layers at: each);
			  yourself ]
]

{ #category : 'tests' }
LmWidthBoundedLayererTest >> testEdgesGoDownByTheirMinimumLength [

	| graph layers |
	graph := self graphOf: #( #a #b #c ) extent: 30 @ 10 edges: #( #( #a #b ) #( #b #c ) ).
	graph edges first minimumLength: 2.
	layers := self layersOf: graph width: 1000.
	self assert: (#( #a #b #c ) collect: [ :each | layers at: each ]) equals: #( 1 3 4 )
]

{ #category : 'tests' }
LmWidthBoundedLayererTest >> testEdgesPassingThroughALayerTakeRoom [
	"The edges from r to b and c pass through the layer of a: with them, b does not fit beside a."

	| layers |
	layers := self layersOf: (self graphOf: #( #r #a #b #c ) extent: 30 @ 10 edges: #( #( #r #a ) #( #r #b ) #( #r #c ) )) width: 70.
	self assert: (#( #r #a #b #c ) collect: [ :each | layers at: each ]) equals: #( 1 2 3 3 )
]

{ #category : 'tests' }
LmWidthBoundedLayererTest >> testNodeWiderThanTheWidthGetsALayerOfItsOwn [

	| graph layers |
	graph := LmGraph new.
	graph addNode: #wide extent: 150 @ 10.
	graph addNode: #small extent: 30 @ 10.
	layers := self layersOf: graph width: 100.
	self assert: (layers at: #wide) equals: 1.
	self assert: (layers at: #small) equals: 2
]

{ #category : 'tests' }
LmWidthBoundedLayererTest >> testNodesWithTheLongestPathBelowComeFirst [

	| layers |
	layers := self layersOf: (self graphOf: #( #x #y #a #b #c ) extent: 30 @ 10 edges: #( #( #a #b ) #( #b #c ) )) width: 30.
	self assert: (layers at: #a) equals: 1.
	self assert: (layers at: #b) equals: 2
]

{ #category : 'tests' }
LmWidthBoundedLayererTest >> testUnconnectedNodesFillLayersUpToTheWidth [

	| layers |
	layers := self layersOf: (self graphOf: #( #a #b #c #d #e ) extent: 30 @ 10 edges: #(  )) width: 100.
	self assert: (#( #a #b #c #d #e ) collect: [ :each | layers at: each ]) equals: #( 1 1 2 2 3 )
]
