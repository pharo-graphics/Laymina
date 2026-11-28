"
I am the common superclass of the tests of the phases of `LmSugiyamaLayout` working on an `LmLayering`: I build layerings given layer by layer, and read them back by model. I hold no test of my own.
"
Class {
	#name : 'LmLayeringTestCase',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'testing' }
LmLayeringTestCase class >> isAbstract [

	^ self == LmLayeringTestCase
]

{ #category : 'helpers' }
LmLayeringTestCase >> layeringOf: anArrayOfLayers edges: anArrayOfPairs [
	"Answer a layering whose layers hold the nodes of the models of anArrayOfLayers, in that order, joined by an edge of weight 1 per pair of models; an edge across several layers goes through a dummy vertex in each."

	^ self layeringOf: anArrayOfLayers weightedEdges: (anArrayOfPairs collect: [ :each | each , #( 1 ) ])
]

{ #category : 'helpers' }
LmLayeringTestCase >> layeringOf: anArrayOfLayers weightedEdges: anArrayOfTriples [
	"Answer a layering whose layers hold the nodes of the models of anArrayOfLayers, in that order, joined by an edge per triple (source model, target model, weight); an edge across several layers goes through a dummy vertex in each."

	| graph level layers |
	graph := LmGraph new.
	anArrayOfLayers do: [ :layer | layer do: [ :each | graph addNode: each extent: 20 @ 10 ] ].
	anArrayOfTriples do: [ :each | (graph addEdgeFromModel: each first toModel: each second) weight: each third ].
	level := LmLevel childrenOf: graph.
	layers := IdentityDictionary new.
	anArrayOfLayers doWithIndex: [ :layer :index | layer do: [ :each | layers at: (graph nodeFor: each) put: index ] ].
	^ LmLayering level: level layers: layers connections: level connections
]

{ #category : 'helpers' }
LmLayeringTestCase >> modelsOfLayer: anIndex of: aLayering [

	^ (aLayering layers at: anIndex) collect: [ :each | each model ] as: Array
]

{ #category : 'helpers' }
LmLayeringTestCase >> namesOfLayersOf: aLayering [
	"Answer the layers of aLayering as arrays of the models of their nodes, each dummy vertex as #dummy."

	^ aLayering layers collect: [ :layer |
		  layer
			  collect: [ :each |
				  each isDummyVertex
					  ifTrue: [ #dummy ]
					  ifFalse: [ each model ] ]
			  as: Array ]
]

{ #category : 'helpers' }
LmLayeringTestCase >> vertexFor: aModel in: aLayering [

	^ aLayering level nodes detect: [ :each | each model = aModel ]
]
